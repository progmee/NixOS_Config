{ config, lib, pkgs, ... }:

# Ambxst's look, and the day/night switch that drives it.
#
# Why this is not a plain xdg.configFile: ~/.config/ambxst/theme.json holds
# `lightMode`, which has to change at sunrise and sunset. A store symlink is
# read-only, so pinning the file declaratively would freeze the shell in one
# mode forever. Instead the file is *rendered* — the template below is the
# declarative half, and the only thing ever merged into it at runtime is
# lightMode. The renderer runs on activation and on every darkman transition,
# so theme.json is rebuilt from this file rather than drifting from it.
#
# The consequence to know about: edits made through the shell's own Settings
# GUI that touch theme.json are overwritten on the next switch or rebuild.
# Every other module (bar.json, dock.json, …) stays GUI-owned.

let
  # ~/.config/ambxst/**config**, which is where Config.qml actually looks —
  # its configDir is `… + "/ambxst/config"`. This module wrote the directory
  # above it, so none of it was ever in force: the running shell had
  # lightMode false, Roboto Condensed and roundness 16 straight out of the
  # bundled preset, whatever darkman and this file agreed between themselves.
  # Which is the other half of why the light theme never reached the bar —
  # the palette in colors.nix was one half, and this is the mode itself.
  configDir = "${config.xdg.configHome}/ambxst/config";

  # Look-and-feel. Every key here overrides config/defaults/theme.js; the
  # surface definitions (srBg, srPanel, …) are left at their defaults so the
  # upstream gradient and halftone work keeps applying — only the colour roles
  # they reference change, and those come from colors.nix.
  theme = {
    # Windows 11 rounds most chrome at 8px; Ambxst applies this as the base
    # radius that Styling.radius(offset) scales from
    roundness = 8;

    # The fonts this configuration already installs system-wide in
    # modules/core/fonts.nix, in place of Ambxst's Roboto Condensed and
    # Iosevka defaults
    font = "Inter";
    fontSize = 14;
    monoFont = "JetBrainsMono Nerd Font";
    monoFontSize = 14;

    # Fluent uses a short, flat transition; the 300ms default reads as sluggish
    # next to it
    animDuration = 200;

    # Windows draws a soft, tight shadow under flyouts rather than a wide one
    shadowOpacity = 0.35;
    shadowBlur = 1;
    shadowYOffset = 1;

    # Leave icons untinted: the palette is a fixed Windows one rather than a
    # wallpaper-derived scheme, so tinting would fight the accent instead of
    # following it
    tintIcons = false;

    enableCorners = true;
  };

  template = pkgs.writeText "ambxst-theme-template.json" (builtins.toJSON theme);

  # Renders theme.json = template + the requested mode. Takes "light" or
  # "dark" so darkman can call it directly.
  applyMode = pkgs.writeShellApplication {
    name = "ambxst-apply-mode";
    runtimeInputs = [ pkgs.jq pkgs.coreutils ];
    text = ''
      mode="''${1:-dark}"
      light=false
      [ "$mode" = "light" ] && light=true

      install -d -m700 ${lib.escapeShellArg configDir}
      target=${lib.escapeShellArg "${configDir}/theme.json"}

      # Render through a temporary file so the shell's FileView never observes
      # a half-written config — it watches this path and reloads on change
      tmp="$(mktemp "${configDir}/.theme.json.XXXXXX")"

      if [ -s "$target" ] && jq -e . "$target" >/dev/null 2>&1; then
        # Patched in place rather than replaced, the way idle.nix patches
        # system.json. The file the shell keeps here is twelve kilobytes of
        # surface definitions — srBg, srPanel and the rest — and this module
        # deliberately owns none of them; overwriting would drop them and
        # leave the validator to refill them on every single transition.
        jq --argjson light "$light" --slurpfile t ${template} \
          '. + $t[0] + {lightMode: $light}' "$target" > "$tmp"
      else
        jq --argjson light "$light" '. + {lightMode: $light}' ${template} > "$tmp"
      fi

      mv -f "$tmp" "$target"
    '';
  };

  # Turns the shell's own light/dark switch into a darkman transition.
  #
  # Ambxst's switch (Dashboard → Wallpapers) sets theme.lightMode and nothing
  # else: Wallpaper.qml reacts to it by re-applying the colour preset, or by
  # re-running matugen, and never touches the wallpaper image. The light and
  # dark images are this configuration's idea, and so are the qt6ct palette and
  # the niri cursor — all three hang off darkman. So a flip of that switch used
  # to repaint the shell and leave everything around it on the old mode.
  #
  # Rather than teach each of those to watch theme.json, the mode stays
  # single-sourced in darkman and the switch is wired back into it: `darkman
  # set` then runs the same scripts a sunrise would. It converges rather than
  # looping, because that run renders theme.json back through applyMode, and
  # this script exits without doing anything once the two already agree.
  syncMode = pkgs.writeShellApplication {
    name = "ambxst-sync-mode";
    runtimeInputs = [ pkgs.jq pkgs.darkman ];
    text = ''
      want=dark
      if [ "$(jq -r '.lightMode // false' ${lib.escapeShellArg "${configDir}/theme.json"} 2>/dev/null)" = "true" ]; then
        want=light
      fi

      have="$(darkman get 2>/dev/null || echo dark)"
      if [ "$want" = "$have" ]; then
        exit 0
      fi

      echo "shell switched to $want, darkman is $have — following" >&2
      darkman set "$want"
    '';
  };
in
{
  home.packages = [ applyMode ];

  # Start in whatever mode darkman decides, but make sure the file exists and
  # matches the template even before the first transition
  home.activation.ambxstTheme = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    run ${lib.getExe applyMode} "$(${lib.getExe' pkgs.darkman "darkman"} get 2>/dev/null || echo dark)"
  '';

  # Replaces what night-theme-switcher does under GNOME: run a script at
  # sunrise and sunset. Keyed per concern, so wallpapers.nix contributes its
  # own entry to the same two lists.
  services.darkman = {
    enable = true;

    settings = {
      # Fixed coordinates rather than geoclue, which night-theme-switcher does
      # use under GNOME. Paris, to match time.timeZone in
      # modules/core/locale.nix; sunrise across France varies by about twenty
      # minutes, so the difference from a real fix is not perceptible.
      #
      # geoclue is not merely unnecessary here, it was actively breaking the
      # session. It hands a location only to a client an authorisation agent
      # has approved, GNOME Shell supplies that agent and niri supplies
      # nothing, so the request died as "GetClient failed: Remote peer
      # disconnected" — and darkman treats a failed location service as fatal.
      # systemd restarted it a minute later, every restart recomputed the mode
      # from the schedule and re-ran the transition scripts, and the count on
      # the day this was found was 141 crashes. The visible symptom was the
      # whole reason this was looked at: picking light mode held for a few
      # seconds and then reverted on its own.
      usegeoclue = false;
      lat = 48.86;
      lng = 2.35;
    };

    lightModeScripts.ambxst-theme = ''
      ${lib.getExe applyMode} light
    '';

    darkModeScripts.ambxst-theme = ''
      ${lib.getExe applyMode} dark
    '';
  };

  # Watch theme.json for the shell writing lightMode into it.
  #
  # Scoped to the niri session because that is the only place Ambxst runs — the
  # GNOME session has night-theme-switcher for the same job and no shell to
  # take a switch from. Wanted by niri.service as well as triggered by the path
  # unit, so a flip made in a previous session is honoured at the next login
  # instead of leaving a light shell over a dark wallpaper.
  systemd.user.paths.ambxst-sync-mode = {
    Unit = {
      Description = "Watch the Ambxst theme for a light/dark switch";
      PartOf = [ "niri.service" ];
    };

    Install.WantedBy = [ "niri.service" ];

    Path.PathChanged = "${configDir}/theme.json";
  };

  systemd.user.services.ambxst-sync-mode = {
    Unit = {
      Description = "Follow the Ambxst light/dark switch with darkman";
      PartOf = [ "niri.service" ];

      # `darkman set` talks to the daemon over D-Bus and fails without it
      Wants = [ "darkman.service" ];
      After = [ "niri.service" "darkman.service" ];
    };

    Install.WantedBy = [ "niri.service" ];

    Service = {
      # No RemainAfterExit, or the path unit would only ever fire once —
      # the same reason niri-cursor.service in hosts/laptop/niri.nix omits it
      Type = "oneshot";
      ExecStart = lib.getExe syncMode;
    };
  };
}
