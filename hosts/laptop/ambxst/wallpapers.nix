{ config, lib, pkgs, ... }:

# Wallpaper and colour-preset selection for the Ambxst session.
#
# The image files themselves are materialised under $XDG_DATA_HOME/wallpapers
# by hosts/laptop/gnome/wallpapers.nix — that module links the flake's
# assets/wallpapers directory through xdg.dataFile so the store copy stays a
# dependency of the generation and survives nix-collect-garbage. Both sessions
# read the same pair, so it is deliberately not duplicated here; if the GNOME
# session is ever dropped, move that one xdg.dataFile line somewhere shared
# rather than deleting it.

let
  wallpaperDir = "${config.xdg.dataHome}/wallpapers/mountains";

  # Ambxst keeps the active wallpaper and colour preset in its cache, not its
  # config, so neither can be a store symlink — xdg.configFile has no reach
  # here and the values have to be written as state.
  stateFile = "${config.xdg.cacheHome}/ambxst/wallpapers.json";

  # Name of the preset shipped by colors.nix. Ambxst looks for
  # <name>/{light,dark}.json under ~/.config/ambxst/colors.
  colorPreset = "Windows11";

  applyWallpaper = pkgs.writeShellApplication {
    name = "ambxst-apply-wallpaper";
    runtimeInputs = [ pkgs.jq pkgs.coreutils ];
    text = ''
      mode="''${1:-dark}"
      wall=${lib.escapeShellArg wallpaperDir}"/$mode.jpg"

      install -d -m700 "$(dirname ${lib.escapeShellArg stateFile})"

      # Pin the colour preset on every transition rather than once at
      # activation. The shell owns this file and rewrites it, so asserting the
      # value each time is what keeps the Windows 11 palette selected instead
      # of falling back to wallpaper-derived matugen colours. Choosing a
      # preset never clears itself — only picking a matugen scheme in the
      # dashboard does that, which is the one thing to avoid.
      tmp="$(mktemp "$(dirname ${lib.escapeShellArg stateFile})/.wallpapers.json.XXXXXX")"
      if [ -f ${lib.escapeShellArg stateFile} ]; then
        jq --arg wall "$wall" --arg preset ${lib.escapeShellArg colorPreset} \
          '. + {currentWall: $wall, activeColorPreset: $preset}' \
          ${lib.escapeShellArg stateFile} > "$tmp"
      else
        jq -n --arg wall "$wall" --arg preset ${lib.escapeShellArg colorPreset} \
          '{currentWall: $wall, activeColorPreset: $preset}' > "$tmp"
      fi
      mv -f "$tmp" ${lib.escapeShellArg stateFile}

      # When the shell is already running, go through its IPC as well: that
      # path repaints immediately instead of waiting for the file watcher, and
      # it is a no-op when nothing is listening.
      ambxst wallpaper "$wall" >/dev/null 2>&1 || true
    '';
  };
in
{
  home.packages = [ applyWallpaper ];

  home.activation.ambxstWallpaper = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    run ${lib.getExe applyWallpaper} "$(${lib.getExe' pkgs.darkman "darkman"} get 2>/dev/null || echo dark)"
  '';

  services.darkman = {
    lightModeScripts.ambxst-wallpaper = ''
      ${lib.getExe applyWallpaper} light
    '';

    darkModeScripts.ambxst-wallpaper = ''
      ${lib.getExe applyWallpaper} dark
    '';
  };
}
