{ pkgs, ... }:

let
  # Name the theme directories are built from. Kept in sync with the dconf keys
  # in hosts/laptop/gnome/extensions/night-theme-switcher.nix, which select
  # "${themeName}-Light" / "${themeName}-Dark" as the shell theme.
  themeName = "fluent-gtk-theme-master";

  # Definition of the Fluent GTK theme derivation
  fluentTheme = pkgs.stdenv.mkDerivation {
    pname = "fluent-gtk-theme";
    version = "0-unstable-2026-08-17";

    # Pinned to a commit rather than archive/refs/heads/master.tar.gz: GitHub
    # regenerates branch archives, so that URL silently follows upstream and the
    # recorded hash was one push away from breaking every rebuild. Bump rev and
    # hash together to update deliberately.
    src = pkgs.fetchFromGitHub {
      owner = "vinceliuice";
      repo = "Fluent-gtk-theme";
      rev = "7a49a464b0188c340101c52965c18190b1c694cf";
      hash = "sha256-O1tmDjie1ow+pWFSdj9roBk7dssNJLVa5/DugffcTVQ=";
    };

    # Disable the default fixup phase to prevent unexpected modifications or errors
    dontFixup = true;

    # Required tools and dependencies for the installation script inside the sandbox
    nativeBuildInputs = [ pkgs.bash pkgs.gtk3 ];

    # Installation phase: prepare the themes directory, patch shebangs, and run
    # the install script.
    #
    # The `name=` prefix is not cosmetic. install.sh names the theme after
    # `${name:-$THEME_NAME}` and stdenv already exports `name` as
    # pname-version, so by default the theme is named after the derivation and
    # bumping the version renames it out from under the dconf keys that select
    # it. Its own -n/--name flag cannot be used instead: upstream parses it into
    # a `_name` variable that nothing ever reads.
    installPhase = ''
      mkdir -p $out/share/themes
      patchShebangs .

      # Execute the official installation script targeting our output directory
      name=${themeName} ./install.sh -d $out/share/themes
    '';
  };
in
{
  # Make the Fluent theme package, extra GNOME themes, and utilities available in the user profile
  home.packages = [
    fluentTheme
    pkgs.gnome-themes-extra
  ];
}
