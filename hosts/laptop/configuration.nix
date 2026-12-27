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
    # untouched — both appear in the greeter's session list.
    ../../modules/desktop/niri.nix

    # The Ambxst package that session runs: upstream with the clock-pill patch
    # applied. Replacing the package rather than the program the compositor
    # starts is deliberate — the comment in the file has the reason.
    ./ambxst-shell.nix

    # The login screen both sessions are picked from. Listed explicitly like
    # the rest: modules/desktop has no default.nix, so nothing here is scanned.
    ../../modules/desktop/greeter.nix

    # What that greeter looks like: the session's own palette, and the NixOS
    # snowflake where its owl was.
    ./greeter.nix

    ../../modules/desktop/sound.nix
    ../../modules/services
  ];

  # Define the network hostname for the system
  networking.hostName = "laptop";

  # Define the system state version (do not change after initial installation)
  system.stateVersion = "26.05";
}