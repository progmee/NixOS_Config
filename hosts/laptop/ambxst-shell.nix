{ inputs, pkgs, ... }:

# The keyboard layout, inside the shell's clock pill.
#
# Everything else was tried first and is written up where it was tried: a
# layer-shell pill of our own (hosts/laptop/ambxst/kbd-layout.nix) and a tray
# icon (which renders once and then never changes, because Ambxst reads a tray
# item's icon only at registration). What is left, and what this does, is add
# the thing to the bar itself — a separator and a label in the same RowLayout
# that already holds the weather glyph and the time, so it comes out as
# `☁ │ 22:04 │ EN` in the shell's own font, colour and divider.
#
# That means patching the shell, which is fair game here: Ambxst ships as a QML
# source tree, not a binary. The patch is one file, ~40 lines, and the whole
# mechanism is that the upstream launcher exports AMBXST_SHELL, pointing at
# that tree — so a copy of the tree with the patch applied and a copy of the
# launcher with that one variable repointed is the entire change.
#
# What this does *not* do any more is hand that launcher to the session as a
# second program to start. It did, and the result was a race it lost: two
# `ambxst` instances came up at login, the stock one took the IPC socket first,
# and the session spent its life on the unpatched tree while the patched one
# exited — with nothing in any log to say so. Replacing programs.ambxst.package
# is what makes that unrepresentable. There is one Ambxst on the system, it is
# this one, and every way in reaches it: the system path, the binds, the
# compositor's spawn-at-startup, `ambxst reload`.
#
# This belongs to the NixOS side for the same reason — the package option is a
# NixOS option, declared by the module imported in modules/desktop/niri.nix.
# It sits under hosts/ rather than in modules/desktop because the patch is this
# machine's, and nothing scans this directory, so configuration.nix lists it.
#
# The cost, stated plainly: when Ambxst updates and Clock.qml moves, the patch
# stops applying and the build fails. That is the good failure — it happens at
# `rebuild`, not in a running session — but it does need fixing by hand. If
# upstream ever grows a layout widget of its own, delete this file and the
# import that points at it.

let
  # The flake's own package rather than config.programs.ambxst.package: the
  # option being defined here cannot be read to define itself.
  upstream = inputs.ambxst.packages.${pkgs.system}.default;

  icons = "${pkgs.nixos-icons}/share/icons/hicolor/scalable/apps";
  nixWhite = "${icons}/nix-snowflake-white.svg";
  nixColour = "${icons}/nix-snowflake.svg";
in
{
  programs.ambxst.package = pkgs.runCommand "ambxst-patched"
    {
      nativeBuildInputs = [ pkgs.gnupatch ];
      meta = upstream.meta // { mainProgram = "ambxst"; };
    }
    ''
      set -euo pipefail

      # -a rather than -r: the package is a join of symlinks into the Qt
      # environment it was built against, and following them would copy that
      # whole closure in by value.
      mkdir -p $out
      cp -a ${upstream}/. $out/
      chmod -R u+w $out

      shellSrc="$(sed -n 's/^export AMBXST_SHELL="\(.*\)"$/\1/p' $out/bin/ambxst)"

      if [ -z "$shellSrc" ]; then
        echo "no AMBXST_SHELL in the launcher — upstream changed it" >&2
        exit 1
      fi

      mkdir -p $out/shell
      cp -r "$shellSrc"/. $out/shell/
      chmod -R u+w $out/shell
      patch -p1 -d $out/shell < ${./ambxst/clock-kbd.patch}

      # An entry in the shell's own tools menu — the briefcase in the bar —
      # for the cheat sheet in hosts/laptop/ambxst/cheatsheet.nix. The list
      # there is a literal in QML rather than anything configurable, so this
      # is the only way in; it runs the same command the two keys do, by name
      # rather than by path, because the shell inherits the session PATH and
      # the sheet is a Home Manager package whose store path this derivation
      # has no way to know.
      patch -p1 -d $out/shell < ${./ambxst/tools-cheatsheet.patch}

      # Tray icons drawn in the bar's foreground colour instead of their own.
      #
      # The applets in this session hand over a white glyph and no light
      # variant, so the light bar had an empty pill where the network and
      # bluetooth icons should be. The patch itself carries the reasoning.
      patch -p1 -d $out/shell < ${./ambxst/systray-tint.patch}

      # The launcher mark, in the accent rather than twice the accent.
      #
      # One line out of the component that tints it: the brightness it paired
      # with colorization doubled the colour instead of normalising the glyph,
      # so the NixOS snowflake came out a washed cyan on both bars. Measured
      # and written up in the patch.
      patch -p1 -d $out/shell < ${./ambxst/launcher-tint.patch}

      # The weather symbol, in a monochrome emoji font.
      #
      # It is an emoji, so it was resolving to Noto Color Emoji, which paints
      # its own colours and ignores the colour the bar asks for. The pair to
      # this is noto-fonts-monochrome-emoji in modules/core/fonts.nix — the
      # patch names the family, that file is what installs it.
      patch -p1 -d $out/shell < ${./ambxst/weather-glyph.patch}

      # The shell's own mark, swapped for the NixOS snowflake.
      #
      # Done by overwriting the assets rather than by patching the four QML
      # files that reference them: that covers every use at once — the
      # launcher button, the settings entry, the notification history — and,
      # unlike a diff, it cannot stop applying when upstream edits those files.
      #
      # Two variants because the shell uses both: the plain one is drawn
      # tinted with the theme colour, so it has to be the monochrome
      # snowflake, while the `-color` pair is shown as-is.
      for mark in ambxst-icon ambxst-logo; do
        cp -f ${nixWhite} $out/shell/assets/ambxst/$mark.svg
        cp -f ${nixColour} $out/shell/assets/ambxst/$mark-color.svg
      done

      # One line of the launcher repointed, so every other variable it sets —
      # Qt plugin paths, the fontconfig file, the backend it execs — keeps
      # coming from upstream rather than being restated here
      sed -i "s|^export AMBXST_SHELL=.*|export AMBXST_SHELL=\"$out/shell\"|" \
        $out/bin/ambxst

      grep -q "AMBXST_SHELL=\"$out/shell\"" $out/bin/ambxst
    '';
}
