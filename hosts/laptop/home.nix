{ config, pkgs, ... }:

{
  # User identification and home directory configuration
  home.username = "progme";
  home.homeDirectory = "/home/progme";

  # State version for Home Manager compatibility
  home.stateVersion = "26.05";

  # Allow Home Manager to manage itself
  programs.home-manager.enable = true;
  
  # Import all individual program modules (each program lives in its own file)
  imports = [
    ../../modules/programs/cli
    ../../modules/programs/apps
    ../../modules/programs/dev

    # Cursor themes, selected by name from both sessions
    ./cursors.nix

    # GNOME session
    ./gnome

    # niri session: the compositor's own configuration, and the Ambxst shell
    # that runs on top of it. Both sessions are configured unconditionally —
    # these only write files, and the greeter decides which one starts.
    ./niri.nix
    ./ambxst
  ];
}