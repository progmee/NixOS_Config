{ config, pkgs, ... }:

{
  # Enable and configure delta as a syntax-highlighting pager for git diffs
  programs.delta = {
    enable = true;

    # Required: without it Home Manager installs delta but never writes
    # core.pager / interactive.diffFilter, so git keeps using its own pager
    enableGitIntegration = true;

    options = {
      side-by-side = true;
      navigate = true;
    };
  };
}