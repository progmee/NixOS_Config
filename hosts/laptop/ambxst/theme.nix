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
  configDir = "${config.xdg.configHome}/ambxst";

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
      jq --argjson light "$light" '. + {lightMode: $light}' ${template} > "$tmp"
      mv -f "$tmp" "$target"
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
      # Ask geoclue, the same source night-theme-switcher uses under GNOME.
      # The coordinates are the fallback for when geoclue has no fix — set to
      # Paris to match time.timeZone in modules/core/locale.nix; sunrise across
      # France varies by about twenty minutes, so this is close enough to be
      # unnoticeable.
      usegeoclue = true;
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
}
