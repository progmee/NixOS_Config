{ config, lib, pkgs, ... }:

# The keyboard cheat sheet, in the shell's own clothes.
#
# niri has a built-in one, but it cannot be themed: its `hotkey-overlay` block
# takes only skip-at-startup and hide-not-bound, and the window is drawn by the
# compositor from hardcoded constants in src/ui/hotkey_overlay.rs. So this is a
# separate window, written against the same Quickshell the Ambxst shell runs
# on, reading the same palette and roundness the shell reads — it follows the
# light/dark switch for free.
#
# Both keys that used to reach niri's overlay now reach this one, and
# hosts/laptop/niri.nix also stops it from appearing at every login. The
# built-in list is still worth having for the rare full view, including the
# binds the Ambxst include brings, and `niri msg action show-hotkey-overlay`
# is how to get it.
#
# Two sources feed it, and neither is a copy:
#
#   * hosts/laptop/binds.nix, the same list hosts/laptop/niri.nix renders into
#     the KDL the compositor reads. Baked in at build time, so the sheet cannot
#     describe a bind that is not actually bound.
#   * ~/.config/ambxst/binds.json for the shell's own shortcuts, read at
#     runtime because the shell owns that file and rewrites it from its UI.
#     Only the `ambxst` section: `custom` holds the hundred-odd window
#     management defaults the shell generates, which would bury the rest.
#
# A note for anyone extending this: build the window out of QtQuick positioners
# (Column/Row/Grid), not QtQuick.Layouts. An Item whose implicitWidth is bound
# to a ColumnLayout child sends Qt into an endless polish and takes Quickshell
# down with a stack overflow in QQuickWindowPrivate::polishItems — reproduced,
# then fixed by switching to positioners.

let
  user = "${config.home.profileDirectory}/bin";
  sys = "/run/current-system/sw/bin";

  colorsJson = "${config.xdg.cacheHome}/ambxst/colors.json";

  # config/theme.json, not the theme.json one level up: the second is the one
  # hosts/laptop/ambxst/theme.nix renders and darkman watches, and the shell
  # does not read it — Config.qml loads `$XDG_CONFIG_HOME/ambxst/config` and
  # nothing else. Reading the same file the shell reads is what makes the
  # sheet's corner radius and font come out as the shell's rather than as a
  # second opinion about them; the two files currently disagree on both.
  themeJson = "${config.xdg.configHome}/ambxst/config/theme.json";

  shellBindsJson = "${config.xdg.configHome}/ambxst/binds.json";

  bindGroups = import ../binds.nix { inherit sys user; };

  # Only what the sheet prints; the actions themselves stay in the KDL
  sheetData = map
    (g: {
      inherit (g) title;
      binds = map (b: { inherit (b) keys title; }) g.binds;
    })
    bindGroups;

  qml = pkgs.writeText "ambxst-cheatsheet.qml" ''
    import QtQuick
    import Quickshell
    import Quickshell.Io
    import Quickshell.Wayland

    ShellRoot {
        id: root

        readonly property var groups: (${builtins.toJSON sheetData})

        property var colors: ({})
        property var theme: ({})
        property var shellGroup: null

        readonly property var allGroups: shellGroup ? groups.concat([shellGroup]) : groups

        function role(name, fallback) {
            return (colors && colors[name]) ? colors[name] : fallback;
        }

        readonly property int rad: theme.roundness !== undefined ? theme.roundness : 8
        readonly property string fontFamily: theme.font ? theme.font : "Inter"
        readonly property int fontSize: theme.fontSize ? theme.fontSize : 14

        // niri spells the modifier "Mod" and the media keys with an XF86
        // prefix; neither is what is printed on a keyboard
        function prettyKeys(keys) {
            return keys.replace(/\bMod\b/g, "Super").replace(/XF86/g, "");
        }

        FileView {
            id: colorsFile
            path: "${colorsJson}"
            watchChanges: true
            onLoaded: {
                try {
                    root.colors = JSON.parse(colorsFile.text());
                } catch (e) {}
            }
            onFileChanged: reload()
        }

        FileView {
            id: themeFile
            path: "${themeJson}"
            watchChanges: true
            onLoaded: {
                try {
                    root.theme = JSON.parse(themeFile.text());
                } catch (e) {}
            }
            onFileChanged: reload()
        }

        FileView {
            id: shellBindsFile
            path: "${shellBindsJson}"
            onLoaded: {
                try {
                    const data = JSON.parse(shellBindsFile.text());
                    const names = { "PERIOD": ".", "COMMA": ",", "SPACE": "Space" };
                    const entries = [];

                    for (const name in data.ambxst) {
                        const bind = data.ambxst[name];
                        if (!bind || !bind.key || bind.key === "null")
                            continue;

                        // A bare tap of Super, which is what the shell stores
                        // for the launcher, is not a bind niri can have: it
                        // fires on press, so the modifier itself would trigger
                        // on the way into every Super+key combo. The shell's
                        // own generator says as much in a comment where the
                        // bind would otherwise be, and writes nothing. Listing
                        // it here would print a key that does nothing — the
                        // launcher is reached by its button in the bar.
                        if (bind.key === "Super_L")
                            continue;

                        const mods = (bind.modifiers || []).map(m => m === "SUPER" ? "Super" : m);

                        const key = names[bind.key] || bind.key;
                        const combo = mods.concat([key]).join("+");

                        entries.push({
                            keys: combo,
                            title: name.charAt(0).toUpperCase() + name.slice(1)
                        });
                    }

                    if (entries.length > 0)
                        root.shellGroup = { title: "Ambxst", binds: entries };
                } catch (e) {}
            }
        }

        PanelWindow {
            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }

            color: "transparent"
            exclusionMode: ExclusionMode.Ignore

            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "ambxst-cheatsheet"
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

            Rectangle {
                anchors.fill: parent
                color: "#000000"
                opacity: 0.45

                MouseArea {
                    anchors.fill: parent
                    onClicked: Qt.quit()
                }
            }

            Rectangle {
                anchors.centerIn: parent

                implicitWidth: content.implicitWidth + 64
                implicitHeight: content.implicitHeight + 64

                // The shell's "popup" surface, value for value: the background
                // role filled, and a two-pixel border in surfaceBright. The
                // first version used a one-pixel outlineVariant, which is why
                // it did not quite look like the shell's own panels.
                radius: root.rad + 4
                color: root.role("background", "#202020")
                border.width: 2
                border.color: root.role("surfaceBright", "#404040")

                focus: true
                Keys.onEscapePressed: Qt.quit()

                Column {
                    id: content
                    x: 32
                    y: 32
                    spacing: 22

                    Text {
                        text: "Keyboard shortcuts"
                        color: root.role("overBackground", "#FFFFFF")
                        font.family: root.fontFamily
                        font.pixelSize: root.fontSize + 6
                        font.bold: true
                    }

                    Grid {
                        columns: 3
                        columnSpacing: 40
                        rowSpacing: 26
                        verticalItemAlignment: Grid.AlignTop

                        Repeater {
                            model: root.allGroups

                            Column {
                                id: groupColumn
                                required property var modelData
                                spacing: 7

                                Text {
                                    text: groupColumn.modelData.title
                                    color: root.role("primary", "#60CDFF")
                                    font.family: root.fontFamily
                                    font.pixelSize: root.fontSize
                                    font.bold: true
                                    bottomPadding: 3
                                }

                                Repeater {
                                    model: groupColumn.modelData.binds

                                    Row {
                                        id: bindRow
                                        required property var modelData
                                        spacing: 12

                                        // The shell's "pane" surface: the
                                        // surface role, and no border at all
                                        Rectangle {
                                            implicitWidth: keyText.implicitWidth + 16
                                            implicitHeight: keyText.implicitHeight + 7
                                            radius: Math.max(root.rad - 4, 2)
                                            color: root.role("surface", "#2B2B2B")

                                            Text {
                                                id: keyText
                                                anchors.centerIn: parent
                                                text: root.prettyKeys(bindRow.modelData.keys)
                                                color: root.role("overSurface", "#FFFFFF")
                                                font.family: root.fontFamily
                                                font.pixelSize: root.fontSize - 2
                                            }
                                        }

                                        Text {
                                            text: bindRow.modelData.title
                                            color: root.role("overSurfaceVariant", "#CCCCCC")
                                            font.family: root.fontFamily
                                            font.pixelSize: root.fontSize - 1
                                            anchors.verticalCenter: parent.verticalCenter
                                        }
                                    }
                                }
                            }
                        }
                    }

                    Text {
                        text: "Esc to close"
                        color: root.role("outline", "#9A9A9A")
                        font.family: root.fontFamily
                        font.pixelSize: root.fontSize - 3
                    }
                }
            }
        }
    }
  '';

  cheatsheet = pkgs.writeShellApplication {
    name = "ambxst-cheatsheet";
    runtimeInputs = [ pkgs.procps ];
    text = ''
      # A second press closes it, which is what a cheat sheet bound to one key
      # should do. The pattern is the config path, so it can only ever match
      # this window and never the shell itself.
      if pkill -f ${qml} 2>/dev/null; then
        exit 0
      fi

      exec ${sys}/quickshell -p ${qml}
    '';
  };
in
{
  # Spawned by Mod+F1, which hosts/laptop/binds.nix points at this name
  home.packages = [ cheatsheet ];
}
