{ lib, ... }:

# Keeps the GNOME app grid exactly as it was.
#
# The Ambxst package is a buildEnv that symlinks a whole toolbox into
# environment.systemPackages, and five of the tools it bundles ship visible
# desktop entries. environment.systemPackages feeds every session, so without
# this they appear in the GNOME application grid too — two network editors and
# two audio panels next to GNOME's own. The rest of the bundle is already
# hidden upstream (nm-applet, Zenity, quickshell and the mod handler all carry
# NoDisplay, and blueman-adapters is restricted with OnlyShowIn).
#
# $HOME/.local/share comes first in XDG_DATA_DIRS, so a file with the same
# desktop-file ID shadows the one from /run/current-system/sw. The entries stay
# launchable by name and keep handling their MIME types — they are only taken
# out of the menus, which is right: under niri these functions are covered by
# Ambxst's own network, Bluetooth and audio panels.

let
  hidden = {
    "be.alexandervanhee.gradia" = "Gradia";
    "blueman-manager" = "Bluetooth Manager";
    "com.github.wwmm.easyeffects" = "EasyEffects";
    "nm-connection-editor" = "Advanced Network Configuration";
    "org.pulseaudio.pavucontrol" = "PulseAudio Volume Control";
  };
in
{
  xdg.dataFile = lib.mapAttrs' (id: label:
    lib.nameValuePair "applications/${id}.desktop" {
      text = ''
        [Desktop Entry]
        Type=Application
        Name=${label}
        Exec=${id}
        NoDisplay=true
      '';
    }
  ) hidden;
}
