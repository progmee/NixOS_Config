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
      // Ambxst — generated at runtime from the shell's own configuration.
      // The placeholder created on activation keeps niri loadable before the
      // shell has ever run; without it niri rejects the whole config.
      include "~/.local/share/ambxst/niri.kdl"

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

          // Fluent rounds window corners at 8px, same as roundness in
          // hosts/laptop/ambxst/theme.nix
          border {
              off
          }
      }

      prefer-no-csd

      // The shell owns the bar, notifications and the lock screen
      spawn-at-startup "${sys}/ambxst"

      // XWayland for the X11 clients this configuration still installs —
      // FreeCAD, the Java tooling and Chrome's native dialogs
      spawn-at-startup "${user}/xwayland-satellite"

      environment {
          DISPLAY ":0"
          NIXOS_OZONE_WL "1"
      }

      screenshot-path "~/Pictures/Screenshots/screenshot-%Y-%m-%d-%H-%M-%S.png"

      window-rule {
          geometry-corner-radius 8
          clip-to-geometry true
      }

      binds {
          // --- Windows muscle memory -----------------------------------
          // Task View
          Mod+Tab { toggle-overview; }

          // File Explorer
          Mod+E { spawn "${sys}/nautilus"; }

          // Lock, through the shell so it uses the Ambxst lock screen
          Mod+L { spawn "${sys}/ambxst" "lock"; }

          // Close, both the Windows and the Wayland spelling
          Alt+F4 { close-window; }
          Mod+Q { close-window; }

          // Snipping Tool, and the plain Print Screen key
          Mod+Shift+S { screenshot; }
          Print { screenshot; }
          Ctrl+Print { screenshot-screen; }
          Alt+Print { screenshot-window; }

          // Virtual desktops. niri stacks workspaces vertically, so the
          // Windows left/right gesture maps onto up/down here — the keys stay
          // the ones the fingers already know.
          Ctrl+Mod+Left  { focus-workspace-up; }
          Ctrl+Mod+Right { focus-workspace-down; }
          Ctrl+Mod+Shift+Left  { move-column-to-workspace-up; }
          Ctrl+Mod+Shift+Right { move-column-to-workspace-down; }

          // Maximise and restore
          Mod+Up   { maximize-column; }
          Mod+Down { fullscreen-window; }

          // Scrolling along the column strip, which is niri's answer to
          // snapping a window to one side
          Mod+Left  { focus-column-left; }
          Mod+Right { focus-column-right; }
          Mod+Shift+Left  { move-column-left; }
          Mod+Shift+Right { move-column-right; }

          // A terminal, bound twice on purpose. Mod+Return is the tiling-WM
          // convention and so is also the binding the shell is most likely to
          // claim for itself in its generated niri.kdl; niri accepts the same
          // key on both sides of an include without complaining, which leaves
          // no way to tell from the config alone which one wins. Ctrl+Alt+T is
          // the GNOME spelling and collides with nothing, so there is always a
          // way in.
          Mod+Return { spawn "${user}/ghostty"; }
          Ctrl+Alt+T { spawn "${user}/ghostty"; }

          // --- Media and hardware keys ---------------------------------
          XF86AudioRaiseVolume allow-when-locked=true { spawn "${sys}/wpctl" "set-volume" "@DEFAULT_AUDIO_SINK@" "5%+" "--limit" "1.0"; }
          XF86AudioLowerVolume allow-when-locked=true { spawn "${sys}/wpctl" "set-volume" "@DEFAULT_AUDIO_SINK@" "5%-"; }
          XF86AudioMute        allow-when-locked=true { spawn "${sys}/wpctl" "set-mute" "@DEFAULT_AUDIO_SINK@" "toggle"; }
          XF86AudioMicMute     allow-when-locked=true { spawn "${sys}/wpctl" "set-mute" "@DEFAULT_AUDIO_SOURCE@" "toggle"; }

          // Brightness goes through the shell so its OSD appears
          XF86MonBrightnessUp   allow-when-locked=true { spawn "${sys}/ambxst" "brightness" "+5"; }
          XF86MonBrightnessDown allow-when-locked=true { spawn "${sys}/ambxst" "brightness" "-5"; }

          XF86AudioPlay { spawn "${sys}/playerctl" "play-pause"; }
          XF86AudioNext { spawn "${sys}/playerctl" "next"; }
          XF86AudioPrev { spawn "${sys}/playerctl" "previous"; }

          // --- Session -------------------------------------------------
          Ctrl+Alt+Delete { spawn "${sys}/ambxst" "run" "powermenu"; }
          Mod+Shift+E { quit; }
      }
    '';
  };

  # niri refuses a config whose include target is missing, and the shell only
  # writes that file once it has started — which it cannot do if the compositor
  # would not load. Seeding an empty placeholder breaks the cycle; Ambxst
  # overwrites it with the real content on first run.
  # Created only when absent: once the shell has written the real thing, an
  # unconditional install would truncate it on every rebuild and take the
  # session's shortcuts with it.
  home.activation.ambxstNiriPlaceholder = lib.hm.dag.entryAfter [ "writeBoundary" ] (
    let placeholder = "${config.xdg.dataHome}/ambxst/niri.kdl"; in
    ''
      if [ ! -e ${lib.escapeShellArg placeholder} ]; then
        run ${pkgs.coreutils}/bin/install -Dm644 /dev/null ${lib.escapeShellArg placeholder}
      fi
    ''
  );
}
