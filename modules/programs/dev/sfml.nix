{ config, pkgs, ... }:

{
  # SFML 3.x — multimedia/graphics library for C++ projects. There is no Home
  # Manager module for it, so the package goes in directly. Discovery relies on
  # the shared PKG_CONFIG_PATH/CMAKE_PREFIX_PATH set in cpp.nix: the nixpkgs
  # build ships lib/pkgconfig/sfml-*.pc alongside lib/cmake/SFML, both of which
  # land in the profile.
  home.packages = with pkgs; [
    sfml
  ];
}
