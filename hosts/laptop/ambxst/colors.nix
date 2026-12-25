{ ... }:

# Windows 11 colour preset for Ambxst.
#
# Ambxst resolves a preset as `<dir>/<name>/{light,dark}.json`, checking the
# directory inside its own package first and `~/.config/ambxst/colors` second,
# then copies the file matching the current mode to ~/.cache/ambxst/colors.json.
# It re-copies whenever theme.lightMode flips, so shipping both files is what
# makes the day/night switch in wallpapers.nix work. The files are only ever
# read, never written, so store symlinks are safe here — unlike theme.json.
#
# Two sources feed the 98 roles:
#
#   * Surfaces, accents and status colours come from the documented Windows 11
#     Fluent tokens — the #0078D4 accent ramp (Light 3 #99EBFF, Light 2 #60CDFF,
#     Light 1 #4CC2FF, base #0078D4, Dark 1 #005FB8, Dark 2 #003E92, Dark 3
#     #001D3D), the neutral stack (#F3F3F3/#FBFBFB light, #202020/#2B2B2B dark)
#     and the critical/success/caution trio.
#   * The ANSI roles (red…white, with their light/Container/Source/Value/over
#     variants) come from Campbell, the Windows Terminal default scheme. Ambxst
#     feeds these to its terminal generators, so Ghostty ends up with real
#     Windows colours rather than tints of the UI palette.
#
# Role semantics, matched against the bundled presets: `*Source` and `*Value`
# hold the scheme's canonical hue and stay fixed across modes; the bare role is
# the mode-tuned tone used in the UI; `*Container` is a filled background and
# `over*` the foreground that sits on it. In light mode the whole ANSI set
# inverts — `white` becomes near-black and `overWhite` near-white.

let
  # Mode-invariant: the hue the scheme is generated from, plus the two pure
  # blacks Ambxst composites shadows and modal scrims with.
  common = {
    sourceColor = "#0078D4";
    scrim = "#000000";
    shadow = "#000000";

    # Campbell's canonical hues. Both halves of each pair are deliberately
    # identical and mode-independent: Source is what the scheme declares,
    # Value is what the generators resolve against.
    redSource = "#C50F1F";
    redValue = "#C50F1F";
    greenSource = "#13A10E";
    greenValue = "#13A10E";
    yellowSource = "#C19C00";
    yellowValue = "#C19C00";
    blueSource = "#0037DA";
    blueValue = "#0037DA";
    magentaSource = "#881798";
    magentaValue = "#881798";
    cyanSource = "#3A96DD";
    cyanValue = "#3A96DD";
    whiteSource = "#CCCCCC";
    whiteValue = "#CCCCCC";
  };

  dark = common // {
    # Neutral stack, darkest to brightest. background is the W11 dark window
    # base; surface is the card tone; the Container ramp walks the control
    # rest/hover/pressed fills.
    background = "#202020";
    surfaceDim = "#181818";
    surfaceContainerLowest = "#1C1C1C";
    surfaceContainerLow = "#242424";
    surface = "#2B2B2B";
    surfaceContainer = "#2C2C2C";
    surfaceContainerHigh = "#323232";
    surfaceContainerHighest = "#383838";
    surfaceBright = "#404040";
    surfaceVariant = "#2D2D2D";
    surfaceTint = "#60CDFF";
    outline = "#9A9A9A";
    outlineVariant = "#3B3B3B";

    overBackground = "#FFFFFF";
    overSurface = "#FFFFFF";
    overSurfaceVariant = "#C5C5C5";

    # Accent. Windows 11 uses Light 2 for accent text and controls on dark,
    # and reserves the base/Dark 1 steps for filled buttons.
    primary = "#60CDFF";
    primaryFixedDim = "#4CC2FF";
    primaryFixed = "#99EBFF";
    primaryContainer = "#005FB8";
    overPrimary = "#001D3D";
    overPrimaryContainer = "#D0EFFF";
    overPrimaryFixed = "#001D3D";
    overPrimaryFixedVariant = "#003E92";
    inversePrimary = "#0078D4";

    # Windows has no second accent hue, so secondary stays neutral — that is
    # what the subtle/secondary text and fills look like in the real shell.
    secondary = "#C5C5C5";
    secondaryContainer = "#383838";
    secondaryFixed = "#E5E5E5";
    secondaryFixedDim = "#C5C5C5";
    overSecondary = "#1C1C1C";
    overSecondaryContainer = "#E5E5E5";
    overSecondaryFixed = "#1C1C1C";
    overSecondaryFixedVariant = "#404040";

    # Tertiary borrows Campbell's cyan so the shell and the terminal share a
    # third hue instead of inventing one.
    tertiary = "#61D6D6";
    tertiaryContainer = "#10474A";
    tertiaryFixed = "#B8F0F0";
    tertiaryFixedDim = "#61D6D6";
    overTertiary = "#06292B";
    overTertiaryContainer = "#B8F0F0";
    overTertiaryFixed = "#06292B";
    overTertiaryFixedVariant = "#1A6063";

    error = "#FF99A4";
    errorContainer = "#442726";
    overError = "#3B0A0E";
    overErrorContainer = "#FFCDD2";

    inverseSurface = "#F3F3F3";
    inverseOnSurface = "#1A1A1A";

    # ANSI set, dark mode: the bright Campbell variants read on #202020 while
    # the base ones are too dark to use as foregrounds.
    red = "#E74856";
    lightRed = "#FF99A4";
    redContainer = "#442726";
    overRed = "#3B0A0E";
    overRedContainer = "#FFCDD2";

    green = "#16C60C";
    lightGreen = "#6CCB5F";
    greenContainer = "#16351A";
    overGreen = "#0A2409";
    overGreenContainer = "#C8EFC0";

    yellow = "#F9F1A5";
    lightYellow = "#FFFBD6";
    yellowContainer = "#3B3416";
    overYellow = "#2B2505";
    overYellowContainer = "#FCE100";

    blue = "#3B78FF";
    lightBlue = "#8CB4FF";
    blueContainer = "#1A2A5C";
    overBlue = "#06112E";
    overBlueContainer = "#CFDCFF";

    magenta = "#B4009E";
    lightMagenta = "#E58FD6";
    magentaContainer = "#3F0A40";
    overMagenta = "#FFE3F8";
    overMagentaContainer = "#F2C7EC";

    cyan = "#61D6D6";
    lightCyan = "#B8F0F0";
    cyanContainer = "#10474A";
    overCyan = "#06292B";
    overCyanContainer = "#B8F0F0";

    white = "#F2F2F2";
    whiteContainer = "#3B3B3B";
    overWhite = "#1C1C1C";
    overWhiteContainer = "#F2F2F2";
  };

  light = common // {
    # Light mode inverts the stack: background is the Mica grey the desktop
    # sits on, and the cards above it get brighter rather than darker.
    background = "#F3F3F3";
    surfaceDim = "#E6E6E6";
    surfaceContainerLowest = "#FFFFFF";
    surfaceContainerLow = "#FBFBFB";
    surface = "#FBFBFB";
    surfaceContainer = "#F5F5F5";
    surfaceContainerHigh = "#EDEDED";
    surfaceContainerHighest = "#E5E5E5";
    surfaceBright = "#FFFFFF";
    surfaceVariant = "#F0F0F0";
    surfaceTint = "#0078D4";
    outline = "#767676";
    outlineVariant = "#D1D1D1";

    overBackground = "#1A1A1A";
    overSurface = "#1A1A1A";
    overSurfaceVariant = "#5E5E5E";

    # On light the accent drops to the base step, which is the one Windows
    # actually paints buttons and selection with.
    primary = "#0078D4";
    primaryFixedDim = "#005FB8";
    primaryFixed = "#99EBFF";
    primaryContainer = "#CFEEFF";
    overPrimary = "#FFFFFF";
    overPrimaryContainer = "#003E92";
    overPrimaryFixed = "#001D3D";
    overPrimaryFixedVariant = "#003E92";
    inversePrimary = "#60CDFF";

    secondary = "#5E5E5E";
    secondaryContainer = "#E5E5E5";
    secondaryFixed = "#EDEDED";
    secondaryFixedDim = "#D1D1D1";
    overSecondary = "#FFFFFF";
    overSecondaryContainer = "#1A1A1A";
    overSecondaryFixed = "#1A1A1A";
    overSecondaryFixedVariant = "#5E5E5E";

    tertiary = "#2D7D9A";
    tertiaryContainer = "#D4F0F5";
    tertiaryFixed = "#B8F0F0";
    tertiaryFixedDim = "#61D6D6";
    overTertiary = "#FFFFFF";
    overTertiaryContainer = "#06292B";
    overTertiaryFixed = "#06292B";
    overTertiaryFixedVariant = "#1A6063";

    error = "#C42B1C";
    errorContainer = "#FDE7E9";
    overError = "#FFFFFF";
    overErrorContainer = "#7A0C14";

    inverseSurface = "#2B2B2B";
    inverseOnSurface = "#F3F3F3";

    # ANSI set, light mode: darkened so each hue stays legible on #F3F3F3,
    # with the Campbell tone demoted to the light* slot.
    red = "#C42B1C";
    lightRed = "#E74856";
    redContainer = "#FDE7E9";
    overRed = "#FFFFFF";
    overRedContainer = "#7A0C14";

    green = "#107C10";
    lightGreen = "#16C60C";
    greenContainer = "#DFF6DD";
    overGreen = "#FFFFFF";
    overGreenContainer = "#0A2409";

    yellow = "#9D5D00";
    lightYellow = "#FCE100";
    yellowContainer = "#FFF4CE";
    overYellow = "#FFFFFF";
    overYellowContainer = "#433519";

    blue = "#0037DA";
    lightBlue = "#3B78FF";
    blueContainer = "#DCE6FF";
    overBlue = "#FFFFFF";
    overBlueContainer = "#06112E";

    magenta = "#881798";
    lightMagenta = "#B4009E";
    magentaContainer = "#F7DDF4";
    overMagenta = "#FFFFFF";
    overMagentaContainer = "#3F0A40";

    cyan = "#2D7D9A";
    lightCyan = "#61D6D6";
    cyanContainer = "#D4F0F5";
    overCyan = "#FFFFFF";
    overCyanContainer = "#06292B";

    white = "#1A1A1A";
    whiteContainer = "#D1D1D1";
    overWhite = "#FFFFFF";
    overWhiteContainer = "#1A1A1A";
  };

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
in
{
  xdg.configFile = {
    "ambxst/colors/Windows11/dark.json".text = builtins.toJSON dark;
    "ambxst/colors/Windows11/light.json".text = builtins.toJSON light;
    "ambxst/colors/Windows11/dark".text = swatch dark;
    "ambxst/colors/Windows11/light".text = swatch light;
  };
}
