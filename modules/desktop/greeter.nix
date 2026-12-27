{ config, lib, pkgs, ... }:

# The login screen.
#
# GDM used to serve both sessions, and it brings GNOME's whole look with it —
# which is the wrong first screen for a machine that boots into niri. greetd is
# the replacement, with Noctalia's greeter on top of it.
#
# ReGreet was tried first and is not what is here, deliberately. Its password
# step never reached greetd: both sides stayed alive and idle, its own log
# stopped at "greetd asks for a secret auth input: Password:", and no PAM line
# for greetd ever appeared in the journal — GTK under cage took the keystrokes
# nowhere. This greeter avoids that whole path: it is QML on Qt, the same
# toolkit the Ambxst shell is built on, and it ships its own wlroots compositor
# (noctalia-greeter-session → noctalia-greeter-compositor) rather than being
# parked inside cage.
#
# The NixOS module wires greetd itself and writes
# /var/lib/noctalia-greeter/greeter.toml, so what is left here is how it should
# look and where it finds the sessions.

let
  # The greeter runs as the `greeter` user, which sees neither the Home Manager
  # profile nor anything under /home — so the cursor theme cannot be the
  # ~/.icons copy hosts/laptop/cursors.nix installs and has to be packaged.
  mogaCursors = pkgs.runCommand "moga-cursors" { } ''
    mkdir -p $out/share/icons
    cp -r ${../../assets/cursors}/moga-dark ${../../assets/cursors}/moga-white $out/share/icons/
    chmod -R u+w $out
  '';

  # Fixed on the dark variant: the greeter runs before any user session, so
  # there is no darkman to ask and nothing to re-render the file for.
  wallpaper = ../../assets/wallpapers/mountains/dark.jpg;
in
{
  services.displayManager.noctalia-greeter = {
    enable = true;

    cursorTheme = {
      name = "moga-dark";
      package = mogaCursors;
    };

    # Keys verified against the schema the greeter itself documents in its
    # binary: "[session] default, [user] default" and "[appearance] …
    # font_family, [appearance.wallpaper] path/fill_mode/fill_color".
    settings = {
      session = {
        # The .desktop Name= field, which `noctalia-greeter sessions` prints —
        # "Niri" and "GNOME" here. Naming the default is what keeps the login
        # form usable from the first boot: ReGreet's equivalent was unset and
        # it held its own button inert until a session was picked by hand.
        default = "Niri";
      };

      user = {
        default = "progme";
      };

      appearance = {
        # No font_family here any more: it belongs with the palette in
        # hosts/laptop/greeter.nix, which sets both to what the session
        # actually renders.

        wallpaper = {
          path = wallpaper;
        };
      };

      cursor = {
        # 32 for the same reason as in hosts/laptop/niri.nix: the moga themes
        # ship nominal sizes 32, 48, 64 and 96 only
        size = 32;
      };
    };
  };

  # Where the greeter looks for sessions.
  #
  # It reads XDG_DATA_DIRS on top of a built-in list that already covers
  # /run/current-system/sw/share — and that one holds only niri.desktop, since
  # GNOME's file is registered through the display-manager tree rather than the
  # system path. Measured with `noctalia-greeter sessions`: with a bare
  # environment it prints "Niri" alone, and with the desktops directory on
  # XDG_DATA_DIRS it prints "Niri" and "GNOME". The greetd module sets no
  # environment at all, so without this line the GNOME session would simply
  # not be offered.
  systemd.services.greetd.environment.XDG_DATA_DIRS = lib.concatStringsSep ":" [
    "${config.services.displayManager.sessionData.desktops}/share"
    "/run/current-system/sw/share"
  ];

  # No enableGnomeKeyring line here, and none is needed: the greetd module
  # builds its PAM stack with useDefaultRules = false, as nothing but a
  # substack of `login` — so that option would render into an empty file —
  # and login's own stack already carries pam_gnome_keyring because
  # services.gnome.gnome-keyring is on. The login keyring is unlocked by the
  # password typed here exactly as it was under GDM.
}
