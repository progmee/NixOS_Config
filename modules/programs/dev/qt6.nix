{ config, pkgs, ... }:

{
  # Qt 6 for building applications. nixpkgs splits Qt into one derivation per
  # upstream module, so each wanted module has to be listed; find_package(Qt6)
  # then resolves them through CMAKE_PREFIX_PATH from cpp.nix, which points at
  # the profile where all of these are merged together.
  #
  # Headers and lib/cmake/Qt6* live in qtbase's default output, not in .dev
  # (that output only carries mkspecs), so the plain attributes are correct.
  #
  # Note that moc/uic/rcc/syncqt land in the profile's libexec, not bin — that
  # is the upstream Qt 6 layout for host tools. CMake picks them up from the Qt6
  # package, so AUTOMOC works; only calling them by hand needs the full path.
  # This relies on modules/core/profile-paths.nix linking /libexec at all: with
  # the NixOS default, find_package(Qt6) dies on the missing Qt6::syncqt before
  # it gets anywhere near a compiler.
  home.packages = with pkgs; [
    qt6.qtbase # Core, Gui, Widgets, Network, DBus, Sql — the Qt6 CMake package
    qt6.qtdeclarative # Qt Quick / QML, plus the qml and qmlcachegen tools
    qt6.qttools # Designer, Linguist, lrelease and the Qt6LinguistTools module
    qt6.qtsvg # SVG image format plugin, needed by most icon themes
    qt6.qtwayland # Wayland platform plugin — the display server under WSLg

    # CMake knows how to drive Qt without qmake, but .pro-based projects and a
    # lot of upstream examples still call it
    qt6.qmake

    # Qt6Gui hard-depends on WrapOpenGL, so without libGL every
    # find_package(Qt6 COMPONENTS Widgets) fails with "Qt6Gui could not be
    # found". Qt's own build takes this from the stdenv, which a user profile
    # does not have. Both outputs are needed: the libraries live in `out` while
    # GL/gl.h and glx.h are in `dev`, and home.packages installs only `out`.
    libglvnd
    libglvnd.dev

    # Optional for Qt, but its absence prints a "Could NOT find
    # WrapVulkanHeaders" at every configure and silently drops QVulkanWindow
    vulkan-headers
  ];

  home.sessionVariables = {
    # Qt locates qtbase's own plugins through the store path baked into
    # libQt6Core, but plugins that ship in a *separate* derivation (qtwayland's
    # platform plugin, qtsvg's imageformat) are invisible to it. Point Qt at the
    # profile, where every module above is merged, or a self-built app aborts
    # with "could not find the Qt platform plugin wayland".
    QT_PLUGIN_PATH = "${config.home.profileDirectory}/lib/qt-6/plugins\${QT_PLUGIN_PATH:+:$QT_PLUGIN_PATH}";

    # Same problem one level up, for `import QtQuick` in QML
    QML2_IMPORT_PATH = "${config.home.profileDirectory}/lib/qt-6/qml\${QML2_IMPORT_PATH:+:$QML2_IMPORT_PATH}";
  };
}
