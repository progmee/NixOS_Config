{ config, pkgs, ... }:

{
  imports = [
    # Include core configuration files
    ../../modules/core/users.nix
    ../../modules/core/locale.nix
    ../../modules/core/nix.nix

    # Make the user profile a complete prefix so find_package() works from it
    ../../modules/core/profile-paths.nix

    ../../modules/services/nix-ld.nix

    # Route sound through the PulseAudio server WSLg provides
    ../../modules/services/pulseaudio.nix

    # Fix WSL visibility on VSCodium
    ./vscodium.nix
  ];

  wsl = {
    enable = true;
    defaultUser = "progme";
    wslConf = {
      interop.appendWindowsPath = false;
    };

    # Windows generates /run/systemd/generator/wsl-mnt-guard.service with a
    # hardcoded `ExecStart=/bin/true`, which NixOS-WSL does not provide — the
    # unit then fails with status=203/EXEC on every rebuild and boot
    extraBin = [
      { src = "${pkgs.coreutils}/bin/true"; }
    ];
  };

  # Disable wireless controlling service to prevent errors
  systemd.services.wpa_supplicant.enable = false;

  # Define the network hostname for the system
  networking.hostName = "wsl";

  # Define the system state version (do not change after initial installation)
  system.stateVersion = "26.05";
}
