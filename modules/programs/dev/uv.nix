{ pkgs, ... }:

{
  # uv — replaces pip/venv/pyenv for day-to-day Python work. It exists next to
  # python.nix rather than instead of it: python.nix provides the interpreter
  # that lives in the profile and that other modules can link against, while uv
  # owns per-project dependency trees under .venv.
  #
  # The reason to use it here at all is that `uv pip install` writes into a venv
  # it creates itself, sidestepping the EXTERNALLY-MANAGED marker that makes
  # bare `pip install` refuse to touch the Nix profile (see python.nix).
  programs.uv = {
    enable = true;

    python = {
      # Interpreters uv manages itself, kept a release or two behind the
      # nixpkgs python3 (3.14) because a lot of wheels lag the newest CPython
      # by months. `uv venv --python 3.12` then works without a download at
      # project setup time.
      #
      # These are python-build-standalone binaries, not Nix builds, so they
      # only run because programs.nix-ld.enable is on in
      # modules/services/nix-ld.nix. Dropping nix-ld breaks them.
      versions = [ "3.13" "3.12" ];

      # Entries without a patch component are installed with --upgrade on every
      # activation, so a `nixos-rebuild switch` reaches the network to check for
      # newer patch releases. Offline rebuilds will report a failed Home Manager
      # activation (the system generation still switches). Pin a full
      # MAJOR.MINOR.PATCH here to opt out of that per entry.

      # Makes the managed set declarative: an interpreter dropped from the list
      # above is uninstalled on the next rebuild. Note this also removes
      # anything installed by hand with `uv python install`.
      prune = true;

      # Deliberately left unset. `--default` would put an unversioned `python`
      # into uv's bin directory, which — depending on PATH order — shadows the
      # python3 that python.nix puts in the profile. Ask for versions
      # explicitly (`uv venv --python 3.12`) instead.
      # default = [ ];
    };
  };
}
