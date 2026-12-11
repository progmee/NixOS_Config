{ config, pkgs, lib, ... }:

let
  # Exclude rclone.nix from cli programs
  cliModules = builtins.filter
    (path: builtins.baseNameOf (toString path) != "rclone.nix")
    (import ../../modules/lib/auto-import.nix ../../modules/programs/cli);
in
{
  # User identification and home directory configuration
  home.username = "progme";
  home.homeDirectory = "/home/progme";

  # State version for Home Manager compatibility
  home.stateVersion = "26.05";

  # Allow Home Manager to manage itself
  programs.home-manager.enable = true;

  # Import CLI modules without rclone.nix, plus dev modules
  imports = cliModules ++ [
    ../../modules/programs/dev
  ];
}