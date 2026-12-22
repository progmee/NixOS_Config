{ config, pkgs, ... }:

{
  # Home Manager packages configuration for C++ workflow
  home.packages = with pkgs; [
    # Core C++ compiler collection (includes g++, gcc)
    gcc

    # GNU Debugger for debugging C++ code
    gdb

    # Cross-platform build system generator
    cmake
    ninja # Faster alternative for project building

    # How SFML, Qt and most C libraries expect to be located
    pkg-config
  ];

  # Shared by every library installed into the profile (sfml.nix, qt6.nix).
  # Without these a library in the Home Manager profile is invisible to the
  # toolchain: pkg-config only looks next to its own store path, and CMake's
  # find_package() never searches the profile
  # (/etc/profiles/per-user/progme, since Home Manager runs as a NixOS module
  # here). Pointing both at it makes
  # `g++ main.cpp $(pkg-config --cflags --libs sfml-all)` and
  # `find_package(Qt6 COMPONENTS Widgets)` work as written.
  #
  # CMAKE_PREFIX_PATH only holds up because modules/core/profile-paths.nix links
  # /include and /libexec into that profile. NixOS does not do so by default,
  # and without it find_package() finds the CMake config and then resolves its
  # targets to files the prefix never linked.
  home.sessionVariables = {
    PKG_CONFIG_PATH = "${config.home.profileDirectory}/lib/pkgconfig\${PKG_CONFIG_PATH:+:$PKG_CONFIG_PATH}";
    CMAKE_PREFIX_PATH = "${config.home.profileDirectory}\${CMAKE_PREFIX_PATH:+:$CMAKE_PREFIX_PATH}";
  };
}
