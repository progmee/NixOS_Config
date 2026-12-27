# The niri key bindings, as data.
#
# Not a module: a plain function returning a list, imported by the two places
# that need it. hosts/laptop/niri.nix renders it into the KDL `binds` block the
# compositor reads, and hosts/laptop/ambxst/cheatsheet.nix renders the same
# list into the cheat sheet the session shows. One source, so the sheet cannot
# drift from what the keys actually do — which is the whole reason the binds
# stopped being hand-written KDL.
#
# Files directly under hosts/<host>/ are not scanned by the auto-importer, so
# this one is only ever reached through those two explicit imports.
#
# Each bind is { keys, action, title } plus an optional `flags` for the KDL
# properties niri accepts between the key and the block. `title` is what the
# cheat sheet prints; `action` is raw KDL, so anything niri understands goes.

{ sys, user }:

[
  {
    title = "Help";
    binds = [
      {
        keys = "Mod+F1";
        action = ''spawn "${user}/ambxst-cheatsheet"'';
        title = "This cheat sheet";
      }
      {
        # niri's own spelling of the same idea, pointed at the same window.
        # Its built-in overlay is no longer bound to anything: it cannot be
        # themed, and this one is. It stays reachable for the rare case where
        # the full merged list is wanted — including the hundred binds the
        # Ambxst include brings — through `niri msg action show-hotkey-overlay`.
        keys = "Mod+Shift+Slash";
        action = ''spawn "${user}/ambxst-cheatsheet"'';
        title = "This cheat sheet";
      }
    ];
  }

  {
    title = "Windows";
    binds = [
      # The shell's application search. It is also on a bare Mod tap, which is
      # how Ambxst ships it (binds.json has launcher at SUPER + Super_L) and
      # how Windows does it — this is the second way in, for when the tap is
      # swallowed by whatever has focus.
      #
      # This key is not free: the Ambxst include binds Mod+Shift+F to
      # maximize-window-to-edges. Overriding it is safe and is what niri's
      # include merging is for — a later `binds` block drops every earlier bind
      # with the same key before appending its own, and the include is at the
      # top of the config while this list is rendered at the bottom.
      {
        keys = "Mod+Shift+F";
        action = ''spawn "${sys}/ambxst" "run" "launcher"'';
        title = "App launcher";
      }

      { keys = "Mod+Return"; action = ''spawn "${user}/ghostty"''; title = "Terminal"; }
      { keys = "Mod+E"; action = ''spawn "${sys}/nautilus"''; title = "File manager"; }
      { keys = "Mod+Tab"; action = "toggle-overview"; title = "Task view"; }
      { keys = "Alt+F4"; action = "close-window"; title = "Close window"; }
      { keys = "Mod+Q"; action = "close-window"; title = "Close window"; }
      { keys = "Mod+Up"; action = "maximize-column"; title = "Maximise"; }
      { keys = "Mod+Down"; action = "fullscreen-window"; title = "Fullscreen"; }
    ];
  }

  {
    title = "Columns and workspaces";
    binds = [
      { keys = "Mod+Left"; action = "focus-column-left"; title = "Focus column left"; }
      { keys = "Mod+Right"; action = "focus-column-right"; title = "Focus column right"; }
      { keys = "Mod+Shift+Left"; action = "move-column-left"; title = "Move column left"; }
      { keys = "Mod+Shift+Right"; action = "move-column-right"; title = "Move column right"; }

      # niri stacks workspaces vertically, so the Windows left/right gesture
      # maps onto up/down here — the keys stay the ones the fingers know
      { keys = "Ctrl+Mod+Left"; action = "focus-workspace-up"; title = "Previous workspace"; }
      { keys = "Ctrl+Mod+Right"; action = "focus-workspace-down"; title = "Next workspace"; }
      {
        keys = "Ctrl+Mod+Shift+Left";
        action = "move-column-to-workspace-up";
        title = "Move to previous workspace";
      }
      {
        keys = "Ctrl+Mod+Shift+Right";
        action = "move-column-to-workspace-down";
        title = "Move to next workspace";
      }
    ];
  }

  {
    title = "Screenshots";
    binds = [
      { keys = "Mod+Shift+S"; action = "screenshot"; title = "Select an area"; }
      { keys = "Print"; action = "screenshot"; title = "Select an area"; }
      { keys = "Ctrl+Print"; action = "screenshot-screen"; title = "Whole screen"; }
      { keys = "Alt+Print"; action = "screenshot-window"; title = "Focused window"; }
    ];
  }

  {
    title = "Media and hardware";
    binds = [
      {
        keys = "XF86AudioRaiseVolume";
        flags = "allow-when-locked=true";
        action = ''spawn "${sys}/wpctl" "set-volume" "@DEFAULT_AUDIO_SINK@" "5%+" "--limit" "1.0"'';
        title = "Volume up";
      }
      {
        keys = "XF86AudioLowerVolume";
        flags = "allow-when-locked=true";
        action = ''spawn "${sys}/wpctl" "set-volume" "@DEFAULT_AUDIO_SINK@" "5%-"'';
        title = "Volume down";
      }
      {
        keys = "XF86AudioMute";
        flags = "allow-when-locked=true";
        action = ''spawn "${sys}/wpctl" "set-mute" "@DEFAULT_AUDIO_SINK@" "toggle"'';
        title = "Mute output";
      }
      {
        keys = "XF86AudioMicMute";
        flags = "allow-when-locked=true";
        action = ''spawn "${sys}/wpctl" "set-mute" "@DEFAULT_AUDIO_SOURCE@" "toggle"'';
        title = "Mute microphone";
      }

      # Brightness goes through the shell so its OSD appears
      {
        keys = "XF86MonBrightnessUp";
        flags = "allow-when-locked=true";
        action = ''spawn "${sys}/ambxst" "brightness" "+5"'';
        title = "Brightness up";
      }
      {
        keys = "XF86MonBrightnessDown";
        flags = "allow-when-locked=true";
        action = ''spawn "${sys}/ambxst" "brightness" "-5"'';
        title = "Brightness down";
      }

      { keys = "XF86AudioPlay"; action = ''spawn "${sys}/playerctl" "play-pause"''; title = "Play / pause"; }
      { keys = "XF86AudioNext"; action = ''spawn "${sys}/playerctl" "next"''; title = "Next track"; }
      { keys = "XF86AudioPrev"; action = ''spawn "${sys}/playerctl" "previous"''; title = "Previous track"; }
    ];
  }

  {
    title = "Session";
    binds = [
      { keys = "Mod+L"; action = ''spawn "${sys}/ambxst" "lock"''; title = "Lock screen"; }
      {
        keys = "Ctrl+Alt+Delete";
        action = ''spawn "${sys}/ambxst" "run" "powermenu"'';
        title = "Power menu";
      }
      { keys = "Mod+Shift+E"; action = "quit"; title = "Quit niri"; }
    ];
  }
]
