{ config, pkgs, ... }:

{
  # Allow unfree packages (proprietary software)
  nixpkgs.config.allowUnfree = true;

  nix.settings.experimental-features = [ "nix-command" "flakes" ];
}