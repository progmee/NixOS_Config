{
  description = "NixOS Flake Configuration with Home-Manager";

  inputs = {
    # Main NixOS unstable channel
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

    # Home Manager input matching the nixpkgs channel version
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nixos-wsl.url = "github:nix-community/NixOS-WSL";

    # Ambxst — Quickshell-based desktop shell for the niri session on the
    # laptop. Only a NixOS module is published upstream (programs.ambxst.*);
    # the shell's own configuration is written from Home Manager instead, see
    # hosts/laptop/ambxst.
    #
    # Deliberately *not* following nixpkgs above. Ambxst's axctl dependency
    # declares `go >= 1.27.1` in its go.mod, and the pin above predates that:
    # it ships Go 1.26.5, and even its go_1_27 attribute is still 1.27rc2.
    # Following would therefore fail the build outright. The cost is a second
    # nixpkgs in the lock and a shell closure that does not share store paths
    # with the system — in exchange this is the combination upstream actually
    # tests. Once the pin above moves past Go 1.27.1, adding
    # `inputs.nixpkgs.follows = "nixpkgs"` here removes the duplicate.
    ambxst.url = "github:Axenide/Ambxst";
  };

  outputs = { self, nixpkgs, home-manager, nixos-wsl, ... }@inputs:
    let
      system = "x86_64-linux";
      pkgs = import nixpkgs {
        inherit system;
        config.allowUnfree = true;
      };
    in
    {
      nixosConfigurations = {
        # Configuration for the physical laptop machine
        laptop = nixpkgs.lib.nixosSystem {
          inherit system;

          # Lets modules/desktop/niri.nix import the Ambxst module from the
          # flake input instead of hard-wiring it into this list, keeping the
          # whole niri session in one file
          specialArgs = { inherit inputs; };

          modules = [
            ./hosts/laptop/configuration.nix

            # Integrate Home Manager as a NixOS module
            home-manager.nixosModules.home-manager
            {
              home-manager.useGlobalPkgs = true;
              home-manager.useUserPackages = true;
              home-manager.users.progme = import ./hosts/laptop/home.nix;
            }
          ];
        };

        # Configuration for Windows Subsystem for Linux (WSL)
        wsl = nixpkgs.lib.nixosSystem {
          inherit system;
          modules = [
            nixos-wsl.nixosModules.default # Connect wsl as a module for flake
            ./hosts/wsl/configuration.nix

            # Integrate Home Manager as a NixOS module
            home-manager.nixosModules.home-manager
            {
              home-manager.useGlobalPkgs = true;
              home-manager.useUserPackages = true;
              home-manager.users.progme = import ./hosts/wsl/home.nix;
            }
          ];
        };
      };

      # Project development environments (devShells)
      devShells.${system} = {
        web = import ./modules/shells/web.nix { inherit pkgs; };
      };
    };
}