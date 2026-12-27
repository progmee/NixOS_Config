{ config, lib, pkgs, ... }:

# Windows 11 colour preset for Ambxst.
#
# Ambxst resolves a preset as `<dir>/<name>/{light,dark}.json`, checking the
# directory inside its own package first and `~/.config/ambxst/colors` second,
# then copies the file matching the current mode to ~/.cache/ambxst/colors.json.
# It re-copies whenever theme.lightMode flips, so shipping both files is what
# makes the day/night switch in wallpapers.nix work. The files are only ever
# read, never written, so store symlinks are safe here — unlike theme.json.
#
# What the 98 roles are and where their values come from is written up in
# hosts/laptop/palette.nix, which holds them; this file is only the rendering.

let
  # The values themselves, shared with hosts/laptop/greeter.nix — the file
  # there explains why they are data rather than a module.
  inherit (import ../palette.nix) dark light;


  # The eight-line sidecar the preset picker renders its swatch from:
  # background followed by the seven hues, in the order the UI expects.
  swatch = p:
    builtins.concatStringsSep "\n" [
      p.background
      p.red
      p.green
      p.yellow
      p.blue
      p.magenta
      p.cyan
      p.white
    ] + "\n";

  # --- The same palette, rendered for Qt --------------------------------
  #
  # The shell writes ~/.config/qt6ct/colors/ambxst.colors on every mode
  # switch, but that file is in KDE's kcolorscheme format ([Colors:Window],
  # [Colors:Selection], …) and qt6ct cannot read it: qt6ct wants three lines
  # of 21 ARGB values in QPalette::ColorRole order. Pointed at the shell's
  # file it parses nothing and silently falls back, which looks like it worked
  # as long as the fallback happens to be dark. So the palette is rendered
  # again here, in the format that is actually read.
  #
  # Consumed by hosts/laptop/ambxst/qt.nix, which writes the qt6ct.conf that
  # selects it, and by the polkit agent's unit in modules/desktop/niri.nix.

  argb = c: "#ff" + lib.removePrefix "#" c;

  # Twenty roles in QPalette order; PlaceholderText is the twenty-first and
  # carries its own alpha, so it is appended rather than listed here.
  qtLine = roles: placeholder:
    builtins.concatStringsSep ", "
      (map argb roles ++ [ ("#80" + lib.removePrefix "#" placeholder) ]);

  qtActive = p: [
    p.overBackground          # WindowText
    p.surfaceContainerHigh    # Button
    p.surfaceBright           # Light
    p.surfaceContainerHighest # Midlight
    p.surfaceDim              # Dark
    p.surfaceContainer        # Mid
    p.overSurface             # Text
    p.overBackground          # BrightText
    p.overSurface             # ButtonText
    p.surfaceContainerLowest  # Base
    p.background              # Window
    p.shadow                  # Shadow
    p.primary                 # Highlight
    p.overPrimary             # HighlightedText
    p.tertiary                # Link
    p.tertiary                # LinkVisited
    p.surfaceContainerLow     # AlternateBase
    p.overBackground          # NoRole
    p.surface                 # ToolTipBase
    p.overSurface             # ToolTipText
  ];

  # Greyed-out controls: every foreground drops to the outline tone and the
  # selection loses its accent, which is what Fluent does with a disabled row.
  qtDisabled = p: [
    p.outline
    p.surfaceContainerHigh
    p.surfaceBright
    p.surfaceContainerHighest
    p.surfaceDim
    p.surfaceContainer
    p.outline
    p.overBackground
    p.outline
    p.surfaceContainerLowest
    p.background
    p.shadow
    p.surfaceContainerHigh
    p.outline
    p.tertiary
    p.tertiary
    p.surfaceContainerLow
    p.overBackground
    p.surface
    p.outline
  ];

  qtScheme = name: p: pkgs.writeText "ambxst-qt6ct-${name}.conf" ''
    [ColorScheme]
    active_colors=${qtLine (qtActive p) p.outline}
    disabled_colors=${qtLine (qtDisabled p) p.outline}
    inactive_colors=${qtLine (qtActive p) p.outline}
  '';

  # qt6ct re-reads its configuration per application start, not on a signal,
  # so the mode switch swaps the file this path points at rather than
  # rewriting qt6ct.conf. Applications already running keep the old palette
  # until they are restarted.
  qtActivePath = "${config.xdg.configHome}/qt6ct/colors/ambxst-active.conf";

  # Both halves of the mode that Ambxst itself does not cover: the Qt palette
  # above, and GTK's dark/light preference.
  #
  # The second one matters more than it looks. Applications do not read dconf
  # for this, they ask the settings portal, and niri's portal configuration
  # prefers the GNOME backend (default=gnome;gtk;) — which answers out of this
  # very key. Nothing was writing it outside the GNOME session, so it kept
  # whatever night-theme-switcher last left there: Ghostty's
  # "dark:Adwaita Dark,light:Adwaita" would have stayed on one variant through
  # every transition. darkman ships a portal backend of its own that would
  # have answered correctly, but the preference list above never reaches it.
  applyPalette = name: p: pkgs.writeShellApplication {
    name = "ambxst-apply-palette-${name}";
    runtimeInputs = [ pkgs.coreutils pkgs.dconf ];
    text = ''
      install -Dm644 ${qtScheme name p} ${qtActivePath}
      dconf write /org/gnome/desktop/interface/color-scheme "'prefer-${name}'"
    '';
  };

  applyDark = applyPalette "dark" dark;
  applyLight = applyPalette "light" light;
in
{
  xdg.configFile = {
    "ambxst/colors/Windows11/dark.json".text = builtins.toJSON dark;
    "ambxst/colors/Windows11/light.json".text = builtins.toJSON light;
    "ambxst/colors/Windows11/dark".text = swatch dark;
    "ambxst/colors/Windows11/light".text = swatch light;
  };

  # Keyed per concern, the way theme.nix and wallpapers.nix already contribute
  # to these two lists.
  services.darkman.darkModeScripts.ambxst-qt-colors = lib.getExe applyDark;
  services.darkman.lightModeScripts.ambxst-qt-colors = lib.getExe applyLight;

  # And seed both on activation, so the file and the key match the mode before
  # the first transition — same reasoning as the theme.json render in theme.nix.
  home.activation.ambxstQtColors = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    if [ "$(${lib.getExe' pkgs.darkman "darkman"} get 2>/dev/null || echo dark)" = light ]; then
      run ${lib.getExe applyLight}
    else
      run ${lib.getExe applyDark}
    fi
  '';
}
