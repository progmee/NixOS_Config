{ config, pkgs, ... }:

{
  # NixOS builds both /run/current-system/sw and /etc/profiles/per-user/<name>
  # with pkgs.buildEnv, and the default pathsToLink links only a hand-picked set
  # that stops at /bin, /lib, /sbin, /share and some /etc and /share subtrees.
  # That is fine for running programs and wrong for building against them: a
  # library's CMake package lands in /lib/cmake but resolves every other path
  # relative to the prefix that holds it, so the profile ends up full of configs
  # pointing at files it never linked. Qt 6 fails outright on it —
  #
  #   The imported target "Qt6::syncqt" references the file
  #      "/etc/profiles/per-user/progme/libexec/syncqt"
  #   but this file does not exist.
  #
  # — and any find_package() would then hand the compiler an
  # INTERFACE_INCLUDE_DIRECTORIES under a /include that is equally absent.
  #
  # Linking these makes the profile a complete install prefix, which is what
  # CMAKE_PREFIX_PATH in modules/programs/dev/cpp.nix already promises.
  environment.pathsToLink = [
    "/include" # Headers — without this every find_package target is unusable
    "/libexec" # Qt 6 host tools: syncqt, moc, uic, rcc, qmlcachegen
    "/mkspecs" # qmake platform definitions
    "/modules" # Qt 6 module descriptions, read by qmake and the CMake package
    "/metatypes" # Qt 6 metatype JSON, needed by qmltyperegistrar
  ];
}
