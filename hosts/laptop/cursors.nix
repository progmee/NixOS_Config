{ ... }:

# The cursor themes, shared by both sessions.
#
# This used to sit in hosts/laptop/gnome, but nothing about it is GNOME's: the
# niri config selects moga-dark by name as well, and a theme installed from the
# GNOME tree would be one deletion away from leaving that reference dangling.
# Listed explicitly in home.nix, since files directly under hosts/<host>/ are
# not scanned.

let
  # Path to cursors directory in assets
  cursorsRoot = ../../assets/cursors;
in
{
  # Install cursor themes into the user profile using XDG data paths
  # GNOME and X11/Wayland look for cursor themes in ~/.local/share/icons/
  home.file = {
    ".icons/moga-dark".source = "${cursorsRoot}/moga-dark";
    ".icons/moga-white".source = "${cursorsRoot}/moga-white";
  };
}
