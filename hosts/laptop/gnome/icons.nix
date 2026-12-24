{ pkgs, ... }:

let
  # Name the icon theme directories are built from — "${themeName}" for the
  # light variant and "${themeName}-dark" for the dark one, as selected in
  # GNOME Tweaks
  themeName = "win11-icon-theme-master";

  # Definition of the Win11 icon theme derivation
  win11Icons = pkgs.stdenv.mkDerivation {
    pname = "win11-icon-theme";
    version = "0-unstable-2025-11-14";

    # Pinned to a commit for the same reason as the GTK theme: the repository
    # has no master branch any more, and GitHub was quietly serving the default
    # branch behind the old archive/refs/heads/master.tar.gz URL.
    src = pkgs.fetchFromGitHub {
      owner = "yeyushengfan258";
      repo = "Win11-icon-theme";
      rev = "a5b460a407da143b32f19a503d7fcebb3edf2371";
      hash = "sha256-+GtOkOVSWlNTdKSs0R86LhnpbBZ21Y0ML3V8pwDUUSc=";
    };

    # Disable the default fixup phase to prevent errors with relative symlinks
    dontFixup = true;

    # Required tools for the installation script inside the sandbox
    nativeBuildInputs = [ pkgs.bash pkgs.gtk3 ];

    # Installation phase: prepare directories, patch shebangs, and run the
    # install script. As with the GTK theme, -n pins the installed name so it
    # stops being whatever stdenv exported as `name`.
    installPhase = ''
      mkdir -p $out/share/icons
      patchShebangs .
      ./install.sh -d $out/share/icons -n ${themeName}
    '';
  };
in
{
  # Make the icon package available in the user profile
  home.packages = [
    win11Icons
  ];
}
