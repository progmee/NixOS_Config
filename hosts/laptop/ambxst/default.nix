{ lib, ... }:

{
  # Automatically and recursively import all .nix files in this directory.
  # Mirrors hosts/laptop/gnome: the NixOS half of the session lives in
  # modules/desktop/niri.nix, everything here is Home Manager.
  imports = import ../../../modules/lib/auto-import.nix ./.;
}
