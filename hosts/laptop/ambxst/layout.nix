{ ... }:

# Windows 11 taskbar layout.
#
# The arrangement hinges on one key: dock.theme = "integrated" moves the app
# buttons *into* the bar (modules/bar/IntegratedDock.qml) instead of drawing a
# separate dock. With the bar at the bottom that produces a single Windows-style
# taskbar — centred app icons, tray and clock pushed to the right — rather than
# two stacked strips, which is what bar+dock at the bottom would otherwise give.
#
# Unlike theme.json these are plain store symlinks, so the shell's Settings GUI
# shows them read-only. That is the deliberate trade: the layout is part of the
# configuration, and `watchChanges` means a rebuild repaints it live without
# restarting the shell. To tune interactively instead, comment this module out,
# adjust in the GUI, then copy the values back here.

let
  bar = {
    # Where Windows keeps the taskbar, and therefore where the clock and the
    # system tray belong
    position = "bottom";

    # A taskbar that hides itself is not a taskbar. Both keys are needed:
    # pinnedOnStartup makes it visible at login, hoverToReveal would otherwise
    # let it retract.
    pinnedOnStartup = true;
    hoverToReveal = false;
    showPinButton = false;

    # Paint the bar with the palette's base tone (#202020 dark / #F3F3F3
    # light), which is the Windows taskbar colour. The value is a gradient
    # stop list — one stop is a flat fill.
    barColor = [ [ "background" 0.0 ] ];

    # France, so 24-hour — matching i18n.extraLocaleSettings in
    # modules/core/locale.nix
    use12hFormat = false;

    # Fullscreen windows cover the taskbar on Windows
    availableOnFullscreen = false;

    launcherIconSize = 24;
  };

  dock = {
    enabled = true;

    # The whole point — app buttons rendered inside the bar
    theme = "integrated";

    # Anything that is not left/right/start/end centres the group, which is
    # the Windows 11 default alignment
    position = "center";

    iconSize = 24;

    # Windows draws an underline under running apps and keeps a Task View
    # button next to them
    showRunningIndicators = true;
    showOverviewButton = true;

    showPinButton = false;

    # The shell's own surfaces must never appear as taskbar entries
    ignoredAppRegexes = [
      "quickshell.*"
      "xdg-desktop-portal.*"
    ];
  };
in
{
  xdg.configFile = {
    "ambxst/bar.json".text = builtins.toJSON bar;
    "ambxst/dock.json".text = builtins.toJSON dock;
  };
}
