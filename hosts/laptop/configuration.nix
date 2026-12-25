{ config, pkgs, ... }:

{
  imports = [
    # Include hardware scan results
    ./hardware-configuration.nix

    # Include core system modules (automatically loads default.nix from core folder)
    ../../modules/core

    # Include desktop and multimedia modules
    ../../modules/desktop/gnome.nix

    # Second, parallel session: niri plus the Ambxst shell. GNOME above is
    # untouched — both appear in the GDM session list.
    ../../modules/desktop/niri.nix

    ../../modules/desktop/sound.nix
    ../../modules/services
  ];

  # Define the network hostname for the system
  networking.hostName = "laptop";

  # Define the system state version (do not change after initial installation)
  system.stateVersion = "26.05";
}