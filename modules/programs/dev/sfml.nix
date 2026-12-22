{ config, pkgs, ... }:

{
  # SFML 3.x — multimedia/graphics library for C++ projects. There is no Home
  # Manager module for it, so the package goes in directly; pkg-config comes
  # along because that is how SFML is meant to be discovered (the nixpkgs build
  # ships lib/pkgconfig/sfml-*.pc alongside lib/cmake/SFML).
  home.packages = with pkgs; [
    sfml
    pkg-config
  ];

  # Nothing in this config sets these, and without them an SFML installed into
  # the Home Manager profile is invisible to the toolchain: pkg-config only
  # looks next to its own store path, and CMake's find_package(SFML) never
  # searches the profile (/etc/profiles/per-user/progme, since Home Manager
  # runs as a NixOS module here). Pointing both at it makes
  # `g++ main.cpp $(pkg-config --cflags --libs sfml-all)` and
  # `find_package(SFML 3 COMPONENTS Graphics Window System)` work as written.
  home.sessionVariables = {
    PKG_CONFIG_PATH = "${config.home.profileDirectory}/lib/pkgconfig\${PKG_CONFIG_PATH:+:$PKG_CONFIG_PATH}";
    CMAKE_PREFIX_PATH = "${config.home.profileDirectory}\${CMAKE_PREFIX_PATH:+:$CMAKE_PREFIX_PATH}";
  };
}
