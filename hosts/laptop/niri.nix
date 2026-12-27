{ config, lib, pkgs, ... }:

# niri configuration for the Ambxst session.
#
# The compositor itself is installed system-wide by modules/desktop/niri.nix;
# Home Manager is used purely to write ~/.config/niri/config.kdl, so the
# package is null and the session units are left to the NixOS module rather
# than being generated a second time here.
#
# The body is raw KDL rather than the module's `settings` attribute set. Two
# reasons: niri's own `niri validate` can check this text exactly as written,
# which is what the comments below are able to claim, and bind names like
# "Mod+Shift+S" map awkwardly through the KDL-value type. The module writes
# extraConfig as the whole file when `settings` is empty, so nothing else has
# to be disabled — and that matters, because two `binds` nodes in one file is
# a hard parse error.
#
# The Ambxst include is the shell's integration point: `ambxst install niri`
# would append exactly this line, and the file behind it is generated at
# runtime from the shell's own binds.json. A `binds` block on each side of an
# include merges cleanly — verified — so the shell keeps its own shortcuts
# while the window management below stays declarative.

let
  # Spawn targets are addressed absolutely. niri resolves a bare name against
  # whatever PATH it inherited, and while niri-session re-execs through a login
  # shell and imports that environment, nothing guarantees it — a session
  # started any other way silently loses every spawn. Two prefixes because the
  # halves come from different profiles: Ghostty and xwayland-satellite are
  # installed by Home Manager, the rest by modules/desktop/niri.nix and GNOME.
  user = "${config.home.profileDirectory}/bin";
  sys = "/run/current-system/sw/bin";

  # Read back rather than repeated, so the restore below cannot drift from what
  # the GNOME session actually wants
  buttonLayoutKey = "/org/gnome/desktop/wm/preferences/button-layout";
  gnomeButtonLayout =
    config.dconf.settings."org/gnome/desktop/wm/preferences".button-layout;

  cursorSizeKey = "/org/gnome/desktop/interface/cursor-size";

  # The binds, and the KDL they turn into.
  #
  # They used to be written out by hand below, which was fine while the only
  # reader was niri. The cheat sheet in hosts/laptop/ambxst/cheatsheet.nix is
  # the second reader, and a list it parsed out of KDL comments would go stale
  # the first time a bind changed — so the list moved to hosts/laptop/binds.nix
  # and both sides render from it.
  bindGroups = import ./binds.nix { inherit sys user; };

  renderBind = b:
    "    ${b.keys}${lib.optionalString (b ? flags) " ${b.flags}"} { ${b.action}; }";

  # The group title is carried into the KDL as a comment, so the generated file
  # still reads the way the hand-written one did
  renderGroup = g:
    "    // ${g.title}\n" + lib.concatMapStringsSep "\n" renderBind g.binds;

  bindsKdl =
    "binds {\n"
    + lib.concatMapStringsSep "\n\n" renderGroup bindGroups
    + "\n}";

  # The cursor block is rendered into an include rather than written into the
  # config below, for the same reason theme.json is rendered in
  # hosts/laptop/ambxst/theme.nix: the dark and light variants have to swap at
  # sunrise and sunset, and this config is a read-only store symlink. niri
  # watches every file it includes and live-reloads when one changes, so
  # rewriting this one is all a mode change has to do.
  cursorInclude = "${config.xdg.configHome}/niri/cursor.kdl";

  # Written by hosts/laptop/ambxst/theme.nix on every darkman transition, and
  # by the shell itself when the mode is switched from its own UI
  themeJson = "${config.xdg.configHome}/ambxst/theme.json";

  # 32 rather than the 24 the GNOME session uses. The moga themes ship nominal
  # sizes 32, 48, 64 and 96 only, and niri matches the requested size exactly
  # instead of scaling the nearest one the way libXcursor does — at 24 every
  # shape failed with "error loading xcursor <name>@24: no default icon" and
  # the session drew niri's built-in cursor instead of this theme.
  #
  # The same number is pushed into cursor-size for the session, because that is
  # the one Wayland clients size their own cursor from — niri's value only
  # covers what the compositor draws itself, so without it a GTK window would
  # hand you a 24px cursor and the desktop under it a 32px one.
  cursorSize = 32;

  # The dconf keys this session overrides, and how each one is handed back when
  # it ends. Takes "apply" or "restore"; the unit below calls both halves.
  #
  # The two are not symmetric on purpose. button-layout has a declared value in
  # hosts/laptop/gnome/default.nix, so it is written back; resetting it would
  # drop to the schema default of "appmenu:close" and leave GNOME without
  # minimize and maximize until the next activation. cursor-size is declared
  # nowhere and is unset in the database, GNOME taking the schema's 24 — so
  # reset returns exactly the state that was there, where writing 24 would pin
  # a value this configuration never chose.
  sessionDconf = pkgs.writeShellApplication {
    name = "niri-session-dconf";
    runtimeInputs = [ pkgs.dconf ];
    text = ''
      case "''${1:-apply}" in
        apply)
          dconf write ${buttonLayoutKey} "':'"
          dconf write ${cursorSizeKey} ${toString cursorSize}
          ;;
        restore)
          dconf write ${buttonLayoutKey} "'${gnomeButtonLayout}'"
          dconf reset ${cursorSizeKey}
          ;;
        *)
          echo "usage: niri-session-dconf [apply|restore]" >&2
          exit 2
          ;;
      esac
    '';
  };

  # Renders cursor.kdl for the mode the shell is actually in.
  #
  # The mode is read from theme.json rather than from darkman, because darkman
  # is not the only thing that changes it: the shell's own light/dark switch,
  # in Dashboard → Wallpapers, writes lightMode straight into that file and
  # tells nothing else about it (Config.qml re-runs matugen on the change and
  # stops there). theme.json is where both paths meet, so watching it catches
  # the sun and the toggle with one mechanism.
  #
  # An explicit "light" or "dark" argument overrides the file, which is what
  # makes the renderer useful to run by hand.
  applyCursor = pkgs.writeShellApplication {
    name = "niri-apply-cursor";
    runtimeInputs = [ pkgs.coreutils pkgs.dconf pkgs.jq ];
    text = ''
      mode="''${1:-}"
      if [ -z "$mode" ]; then
        # Absent, unreadable or without the key, fall back to dark — the same
        # default the shell itself ships in config/defaults/theme.js
        if [ "$(jq -r '.lightMode // false' ${lib.escapeShellArg themeJson} 2>/dev/null)" = "true" ]; then
          mode=light
        else
          mode=dark
        fi
      fi

      theme=moga-dark
      [ "$mode" = "light" ] && theme=moga-white

      target=${lib.escapeShellArg cursorInclude}
      install -d -m700 "$(dirname "$target")"

      # Through a temporary file, because niri reloads on any change to an
      # included file and must never read a half-written one
      tmp="$(mktemp "$(dirname "$target")/.cursor.kdl.XXXXXX")"
      printf 'cursor {\n    xcursor-theme "%s"\n    xcursor-size %d\n}\n' \
        "$theme" ${toString cursorSize} > "$tmp"
      mv -f "$tmp" "$target"

      # niri hands the theme to clients as XCURSOR_THEME when it spawns them,
      # so on its own the reload above would leave every already-running
      # application on the previous variant. GTK takes this key from the
      # settings portal and follows it live — it is the one
      # hosts/laptop/gnome/extensions/night-theme-switcher.nix sets under
      # GNOME, set to the same two values at the same two moments.
      dconf write /org/gnome/desktop/interface/cursor-theme "'$theme'"
    '';
  };
in
{
  wayland.windowManager.niri = {
    enable = true;

    # programs.niri in modules/desktop/niri.nix already installs the compositor
    # and registers the GDM session
    package = null;
    systemd.enable = false;

    # GNOME already provides xdg-desktop-portal-gnome system-wide, and
    # programs.niri.useNautilus wires niri's own portal preference. Letting the
    # Home Manager module add portals as well would put a second, user-level
    # portal configuration in front of both sessions.
    portalPackage = null;

    # Follows from package = null, but spelled out: the include below points at
    # a file Ambxst writes at runtime, which cannot exist inside a build
    # sandbox, so validation has to stay off regardless.
    checkConfig = false;

    extraConfig = ''
      // Ambxst — generated at runtime from the shell's own configuration, so
      // optional for the same reason the cursor include below is: the file
      // cannot exist before the shell has run once, and a missing include is
      // otherwise a hard error that would stop niri from starting at all.
      include optional=true "~/.local/share/ambxst/niri.kdl"

      input {
          keyboard {
              xkb {
                  // Same pair and toggle as the GNOME session configures in
                  // modules/desktop/gnome.nix
                  layout "us,ru"
                  options "grp:alt_shift_toggle"
              }
          }

          touchpad {
              tap
              natural-scroll
              dwt
          }

          // Windows does not warp the pointer to the focused window
          focus-follows-mouse max-scroll-amount="0%"
      }

      layout {
          gaps 8
          center-focused-column "never"

          preset-column-widths {
              proportion 0.33333
              proportion 0.5
              proportion 0.66667
          }

          default-column-width { proportion 0.5; }

          focus-ring {
              width 2
              // Windows 11 accent, matching primary in the dark palette
              active-color "#60CDFF"
              inactive-color "#3B3B3B"
          }

          // The focus ring above already marks the active window; a border on
          // top of it would double the outline on every window at once
          border {
              off
          }
      }

      // The cursor. The same moga themes the GNOME session uses, installed to
      // ~/.icons by hosts/laptop/cursors.nix — niri reads none of GNOME's
      // settings, so which one is in use is decided by the file below, which
      // darkman rewrites at sunrise and sunset.
      //
      // optional, because the renderer runs on activation and at every
      // transition but cannot have run before the very first one; without it
      // a missing file is a hard error and niri would not start at all.
      include optional=true "~/.config/niri/cursor.kdl"

      prefer-no-csd

      // niri shows its "Important Hotkeys" window once per session unless
      // told not to. Nothing binds that window any more — both keys go to the
      // cheat sheet in hosts/laptop/ambxst/cheatsheet.nix — so greeting every
      // login with the one panel this configuration deliberately replaced
      // would be odd. It is still there for `niri msg action
      // show-hotkey-overlay`, which is the way to see the full merged list.
      hotkey-overlay {
          skip-at-startup
      }

      // The shell owns the bar, notifications and the lock screen. The one in
      // the system path is the patched one — hosts/laptop/ambxst-shell.nix
      // replaces the package itself rather than slipping a second launcher in
      // here, so this line does not have to know the patch exists.
      spawn-at-startup "${sys}/ambxst"

      // XWayland for the X11 clients this configuration still installs —
      // FreeCAD, the Java tooling and Chrome's native dialogs
      spawn-at-startup "${user}/xwayland-satellite"

      environment {
          DISPLAY ":0"
          NIXOS_OZONE_WL "1"

          // Qt applications started from this session pick up the Ambxst
          // palette through qt6ct — hosts/laptop/ambxst/qt.nix writes the file
          // that selects the colour scheme the shell generates. This block
          // rather than a session variable, because home.sessionVariables
          // would reach the GNOME session too, and there the palette would
          // follow darkman while everything around it follows GNOME's own
          // day/night switch.
          //
          // QT_PLUGIN_PATH carries the platform theme plugin itself. Adding a
          // directory here is additive: every Qt application nixpkgs ships is
          // wrapped with its own paths *prefixed*, so this one is searched
          // after theirs rather than in place of them.
          QT_QPA_PLATFORMTHEME "qt6ct"
          QT_PLUGIN_PATH "${pkgs.kdePackages.qt6ct}/lib/qt-6/plugins"
      }

      screenshot-path "~/Pictures/Screenshots/screenshot-%Y-%m-%d-%H-%M-%S.png"

      window-rule {
          // 12 rather than the 8 of roundness in hosts/laptop/ambxst/theme.nix:
          // the shell's outer surfaces — the bar's screen corners, the popups —
          // are drawn with Styling.radius(4), so they land at roundness + 4.
          // Matching that number here is what makes a window corner and the
          // panel corner next to it read as the same curve.
          geometry-corner-radius 12
          clip-to-geometry true
      }

      // VSCodium remembers that its window was maximized and asks for that
      // state again on every launch. niri grants it by handing the window the
      // whole working area — outside the column layout, so none of the gaps
      // above apply and, being a maximized window, it is drawn square rather
      // than clipped to the radius. The result is the one window on screen
      // that touches the bar and has sharp corners.
      //
      // false rather than simply unmaximizing by hand once: the state is
      // stored per window in VSCodium's own storage.json and comes back the
      // next time one is opened maximized. This drops the request at the point
      // niri would honour it, so the window joins the layout like any other.
      window-rule {
          match app-id="^codium$"
          open-maximized false
      }

      ${bindsKdl}
    '';
  };

  # The settings this session overrides for as long as it runs: no titlebar
  # buttons, and a cursor sized to match what the compositor draws.
  #
  # niri draws no buttons itself — prefer-no-csd above leaves it with borders
  # and the focus ring — so every button still on screen is drawn by the
  # application: GTK and libadwaita headerbars, and Chrome's own titlebar. All
  # of them take their layout from one GNOME key, which they read through the
  # settings portal rather than from GTK's own settings.ini, so that file is
  # not an alternative. The cursor size comes from a second key the same way.
  #
  # Both keys belong to the user rather than to a session, and GDM still offers
  # GNOME — where minimize and close are the only way to do either with the
  # mouse, and where a 32px cursor was never asked for. Hence a unit tied to
  # the compositor rather than lines in hosts/laptop/gnome/default.nix: it
  # applies the overrides when niri starts and hands the keys back when niri
  # stops. Applications follow live, the portal signals the change.
  #
  # One rough edge worth knowing: `nixos-rebuild switch` from inside the niri
  # session re-applies the GNOME button layout, because Home Manager writes
  # dconf on activation and this oneshot has already run. `systemctl --user
  # restart niri-session-dconf` applies it again.
  systemd.user.services.niri-session-dconf = {
    Unit = {
      Description = "Session-local dconf overrides for niri";
      PartOf = [ "niri.service" ];
      After = [ "niri.service" ];
    };

    Install.WantedBy = [ "niri.service" ];

    Service = {
      Type = "oneshot";
      RemainAfterExit = true;

      ExecStart = "${lib.getExe sessionDconf} apply";
      ExecStop = "${lib.getExe sessionDconf} restore";
    };
  };

  # Exposed so the renderer can be run by hand, the way ambxst-apply-mode is
  home.packages = [ applyCursor ];

  # Render once on activation, so cursor.kdl exists and matches before any
  # session starts — the include above is optional, and until the file is there
  # niri draws its own built-in cursor.
  #
  # After ambxstTheme rather than merely after the write boundary: that entry
  # is what renders theme.json, and reading the mode out of a file that this
  # same activation is about to rewrite is how the two would disagree.
  home.activation.niriCursor = lib.hm.dag.entryAfter [ "ambxstTheme" ] ''
    run ${lib.getExe applyCursor}
  '';

  # Re-render whenever the mode changes, and once when the session starts.
  #
  # The service is wanted by niri.service as well as triggered by the path
  # unit, and that second trigger is not redundant: activation runs on rebuild
  # and the path unit only fires on a change, so a transition that happened
  # while the GNOME session was up would otherwise leave cursor.kdl stale until
  # the next one.
  #
  # Deliberately not a darkman light/dark script, unlike theme.nix and
  # wallpapers.nix: darkman rewrites theme.json through those, so the watch
  # below already covers every transition, and an entry there as well would
  # write the file twice and make niri reload twice for one sunrise.
  systemd.user.paths.niri-cursor = {
    Unit = {
      Description = "Watch the Ambxst theme for light/dark changes";
      PartOf = [ "niri.service" ];
    };

    Install.WantedBy = [ "niri.service" ];

    # theme.json is replaced by a rename rather than written in place, which is
    # a change to the directory entry — PathChanged covers that as well as an
    # ordinary write
    Path.PathChanged = themeJson;
  };

  systemd.user.services.niri-cursor = {
    Unit = {
      Description = "Apply the cursor theme for the current light/dark mode";
      PartOf = [ "niri.service" ];
      After = [ "niri.service" ];
    };

    Install.WantedBy = [ "niri.service" ];

    Service = {
      # No RemainAfterExit here, unlike niri-button-layout below: the path unit
      # cannot retrigger a service it still considers active, so the cursor
      # would follow the first mode change of the session and no others.
      Type = "oneshot";
      ExecStart = lib.getExe applyCursor;
    };
  };

}
