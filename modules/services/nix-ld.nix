{ config, pkgs, ... }:

{
    # Enable nix-ld to provide a standard dynamic linker for non-Nix binaries
    programs.nix-ld.enable = true;

    # What goes in here is the set of shared libraries that pre-built binaries
    # expect to find in /usr/lib. The driving case is Python wheels installed by
    # pip/uv: a manylinux wheel bundles its own code but still dlopen()s system
    # libraries by bare soname, and NixOS has no /usr/lib for it to look in.
    # The uv-managed interpreters configured in modules/programs/dev/uv.nix also
    # depend on this being enabled — they are python-build-standalone builds,
    # not Nix builds.
    #
    # To extend: when an import fails with `libFOO.so.N: cannot open shared
    # object file`, find the nixpkgs package shipping that soname and append it.
    programs.nix-ld.libraries = with pkgs; [
        zlib
        stdenv.cc.cc
        openssl

        # C-extension glue. libffi backs cffi/ctypes-based wheels; the
        # compression and sqlite libraries are what a non-Nix interpreter looks
        # for when importing bz2/lzma/sqlite3 from the standard library.
        libffi
        bzip2
        xz
        sqlite

        # Anything that draws. opencv-python, pygame and the matplotlib GUI
        # backends pull libGL plus libgthread-2.0 out of glib.
        libGL
        glib

        # X11 client libraries, needed by the same graphical wheels and by
        # Qt-based ones (PyQt/PySide installed from PyPI rather than nixpkgs).
        libx11
        libxext
        libxrender
        libsm
        libice
        libxkbcommon

        # Font stack the Qt/matplotlib wheels resolve text through.
        fontconfig
        freetype
    ];
}
