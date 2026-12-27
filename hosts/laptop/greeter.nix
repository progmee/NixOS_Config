{ pkgs, ... }:

# The login screen's colours and its mark.
#
# modules/desktop/greeter.nix is the wiring — greetd, the session list, the
# cursor. This is what the thing looks like, and it is a host file because
# both halves of it are this machine's: the palette is the preset
# hosts/laptop/ambxst/colors.nix hands the shell, and the mark is the NixOS
# snowflake the shell already wears after hosts/laptop/ambxst-shell.nix.
#
# The point of the palette here is that it is not a copy. hosts/laptop/
# palette.nix holds the values, this reads sixteen of them, and the login
# screen cannot drift from the session it leads into.

let
  # Dark only: the greeter runs before any user session, so there is no
  # darkman to ask — the same reason the wallpaper next door is fixed.
  inherit (import ./palette.nix) dark;

  icons = "${pkgs.nixos-icons}/share/icons/hicolor/scalable/apps";

  # The greeter's mark, swapped for the NixOS snowflake.
  #
  # It is one file — share/noctalia-greeter/assets/noctalia.svg, the owl at
  # the bottom of the screen — and the greeter finds its assets relative to
  # its own binary ("using assets from …/share/noctalia-greeter/assets" in its
  # log), so a copy of the package with that file replaced is the whole
  # change. `appearance.hide_logo` is the other way out, if no mark at all
  # ever reads better than this one.
  #
  # -a rather than -r for the same reason as in hosts/laptop/ambxst-shell.nix:
  # most of the tree is symlinks into the Qt environment.
  greeter = pkgs.runCommand "noctalia-greeter-nix-logo"
    {
      meta = pkgs.noctalia-greeter.meta // { mainProgram = "noctalia-greeter"; };
    }
    ''
      mkdir -p $out
      cp -a ${pkgs.noctalia-greeter}/. $out/
      chmod -R u+w $out

      logo=$out/share/noctalia-greeter/assets/noctalia.svg
      test -f "$logo"
      cp -f ${icons}/nix-snowflake.svg "$logo"
    '';
in
{
  services.displayManager.noctalia-greeter = {
    package = greeter;

    # The font the shell is actually set in — Ambxst's own, which it reads
    # from ~/.config/ambxst/config/theme.json. Not the Inter that
    # hosts/laptop/ambxst/theme.nix asks for: that file is written one
    # directory above the one the shell loads, so its font never arrives.
    # This follows what is on screen rather than what was intended; if that
    # mismatch is ever fixed, this line moves with it.
    #
    # Fontconfig is system-wide and the Ambxst module installs Roboto, so the
    # greeter user resolves the name without a profile of its own.
    settings.appearance.font_family = "Roboto Condensed";

    # Sixteen roles, and all sixteen are required: the greeter drops an
    # incomplete table on the floor without a word in any log. `hover` is the
    # one that is easy to miss — the table was silently ignored until it was
    # there, which is why this comment exists.
    #
    # The two surfaces are the mapping worth explaining. The greeter paints
    # the screen in `surface` and the login card in `surface_variant`, so they
    # take the shell's `background` and `surface` — the same pair, in the same
    # order, that the bar's popups and panes use.
    settings.appearance.palette = {
      primary = dark.primary;
      on_primary = dark.overPrimary;

      secondary = dark.secondary;
      on_secondary = dark.overSecondary;

      tertiary = dark.tertiary;
      on_tertiary = dark.overTertiary;

      error = dark.error;
      on_error = dark.overError;

      surface = dark.background;
      on_surface = dark.overBackground;

      surface_variant = dark.surface;
      on_surface_variant = dark.overSurfaceVariant;

      # surfaceBright rather than either outline role: it is what the shell
      # draws its popup borders with, and the greeter uses this for the same
      # job — the edge of the card and of the password field.
      outline = dark.surfaceBright;

      shadow = dark.shadow;

      # The control-hover fill from the Windows 11 ramp, and the foreground
      # that already sits on it everywhere else in the session.
      hover = dark.surfaceContainerHigh;
      on_hover = dark.overSurface;
    };
  };
}
