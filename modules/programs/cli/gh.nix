{ config, pkgs, ... }:

{
  # Enable and configure the GitHub CLI (gh) via Home Manager
  programs.gh = {
    enable = true;

    settings = {
      # Remotes in this setup are SSH (git@github.com:...), so `gh repo clone`
      # and `gh pr checkout` should stay on SSH rather than falling back to the
      # HTTPS default and asking for a credential helper.
      git_protocol = "ssh";

      # Match core.editor from git.nix so `gh pr create` and friends open the
      # same editor as `git commit`
      editor = "micro";

      # Prompts are what make `gh pr create` / `gh repo create` usable
      # interactively; keep them on explicitly rather than relying on the
      # upstream default
      prompt = "enabled";

      aliases = {
        pv = "pr view";
        pc = "pr create";
        prs = "pr list";
        iv = "issue view";
        il = "issue list";
      };
    };
  };
}
