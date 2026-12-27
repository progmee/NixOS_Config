{ config, pkgs, ... }:

# The Qt half of the Ambxst palette: the qt6ct configuration that selects it.
#
# The scheme itself is rendered by colors.nix, which also swaps it at sunrise
# and sunset — see the comment there for why the shell's own
# ~/.config/qt6ct/colors/ambxst.colors could not be used directly.
#
# What it is for: the polkit agent wired up in modules/desktop/niri.nix.
# hyprland-qt-support derives every colour it draws from the Qt palette, so
# this is the difference between a dialog that happens to be dark and one
# painted in the shell's own tones. The niri session exports
# QT_QPA_PLATFORMTHEME=qt6ct for everything the compositor spawns, so other Qt
# applications pick the palette up as well — those that respect it. qBittorrent
# does not: it paints its own light theme regardless, and has a colour setting
# of its own for that.
#
# Fonts match theme.nix rather than Qt's defaults; the trailing field list is
# QFont's serialised form, which is what qt6ct expects on both keys.

{
  home.packages = [ pkgs.kdePackages.qt6ct ];

  # Not a settings-attrset module: Home Manager's qt.* options write session
  # variables for every session, GNOME included, and the palette here follows
  # darkman rather than GNOME's own day/night switch.
  xdg.configFile."qt6ct/qt6ct.conf".text = ''
    [Appearance]
    custom_palette=true
    color_scheme_path=${config.xdg.configHome}/qt6ct/colors/ambxst-active.conf
    standard_dialogs=default
    style=Fusion

    [Fonts]
    fixed="JetBrainsMono Nerd Font,14,-1,5,400,0,0,0,0,0,0,0,0,0,0,1"
    general="Inter,14,-1,5,400,0,0,0,0,0,0,0,0,0,0,1"
  '';
}
