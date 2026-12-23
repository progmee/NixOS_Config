{ config, pkgs, ... }:

let
  # Threading runtime the mingwW64 gcc is built against (its libstdc++ pulls in
  # <mcfgthread/gthr.h>); kept as a let-binding so both variables below point at
  # the same build
  mcfgthreads = pkgs.pkgsCross.mingwW64.windows.mcfgthreads;
in
{
  # MinGW-w64 cross toolchain — produces Windows .exe binaries from this WSL
  # host. buildPackages.gcc is the half that *runs* on Linux and *targets*
  # x86_64-w64-mingw32, so it is the only piece the profile needs; it lands in
  # PATH as x86_64-w64-mingw32-gcc / x86_64-w64-mingw32-g++, exactly the names
  # cmake/toolchains/mingw-w64-x86_64.cmake (CMake preset `windows`) expects.
  home.packages = [
    pkgs.pkgsCross.mingwW64.buildPackages.gcc
  ];

  # The cc-wrapper bakes in the mingw-w64 headers and the gcc libdir, but it
  # only *propagates* mcfgthreads — that one is normally injected by the cross
  # stdenv's setup hook, which never runs when the compiler is called straight
  # from PATH. Without these, `#include <iostream>` dies on a missing
  # mcfgthread/gthr.h and the link fails on -lmcfgthread.
  #
  # The flags go through the wrapper's target-salted variables rather than
  # home.packages on purpose: the suffix scopes them to this one cross
  # toolchain, so the native gcc from cpp.nix never sees them, and the Windows
  # libmcfgthread*.dll.a / mcfgthread.pc stay out of the profile where the
  # shared PKG_CONFIG_PATH would offer them to native builds.
  home.sessionVariables = {
    NIX_CFLAGS_COMPILE_x86_64_w64_mingw32 = "-isystem ${mcfgthreads.dev}/include";
    NIX_LDFLAGS_x86_64_w64_mingw32 = "-L ${mcfgthreads}/lib";
  };
}
