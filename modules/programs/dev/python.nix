{ pkgs, ... }:

{
  # CPython 3 interpreter with pip. There is no Home Manager `programs.python`
  # module, so the package goes in directly.
  #
  # pip has to be selected through withPackages rather than added as a separate
  # `python3Packages.pip` entry: a bare pip would be wrapped against its own
  # store-path interpreter, so `pip` and `python3` would disagree about which
  # site-packages they see. withPackages builds one environment where
  # `python3 -m pip` and `pip` are the same installation.
  home.packages = with pkgs; [
    (python3.withPackages (ps: with ps; [
      pip

      # Needed because the interpreter ships lib/python3.x/EXTERNALLY-MANAGED
      # and nixpkgs disables the per-user site directory, so `pip install` and
      # `pip install --user` both refuse to run against the profile. pip is
      # usable inside a virtual environment — `python3 -m venv .venv` and
      # `source .venv/bin/activate` give a writable prefix where it behaves
      # normally. virtualenv is here for the faster/standalone variant of the
      # same workflow.
      virtualenv
    ]))
  ];
}
