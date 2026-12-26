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
  # The directory Ambxst scans, and the theme folder inside it holding the
  # light/dark pair. Both are needed: the shell derives the active wallpaper
  # from the *scan* of wallPath rather than from currentWall directly
  # (currentWallpaper resolves to wallpaperPaths[currentIndex], and
  # scanWallpapers is what maps currentWall onto an index). Pointing wallPath
  # at the parent keeps "mountains" as a subfolder filter in the picker and
  # leaves room for more theme folders later.
  wallpaperRoot = "${config.xdg.dataHome}/wallpapers";
  wallpaperDir = "${wallpaperRoot}/mountains";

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
      #
      # wallPath has to go in alongside it. The shell only treats a file as the
      # active wallpaper once that file turns up in its scan of wallPath, and
      # when the key is empty it silently substitutes its own bundled
      # directory — which is why setting currentWall on its own looked like
      # nothing happened at all.
      #
      # perScreenWallpapers has to be rewritten rather than left alone: the
      # shell prefers that map over currentWall when it holds an entry for the
      # screen, so a stale entry would quietly win. Remapping the existing keys
      # instead of clearing them keeps per-monitor assignments intact on a
      # multi-head setup.
      tmp="$(mktemp "$(dirname ${lib.escapeShellArg stateFile})/.wallpapers.json.XXXXXX")"
      if [ -f ${lib.escapeShellArg stateFile} ]; then
        jq --arg wall "$wall" --arg dir ${lib.escapeShellArg wallpaperRoot} \
           --arg preset ${lib.escapeShellArg colorPreset} \
          '. + {currentWall: $wall, wallPath: $dir, activeColorPreset: $preset}
             | .perScreenWallpapers |= (if type == "object" then with_entries(.value = $wall) else {} end)' \
          ${lib.escapeShellArg stateFile} > "$tmp"
      else
        jq -n --arg wall "$wall" --arg dir ${lib.escapeShellArg wallpaperRoot} \
           --arg preset ${lib.escapeShellArg colorPreset} \
          '{currentWall: $wall, wallPath: $dir, activeColorPreset: $preset}' > "$tmp"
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
