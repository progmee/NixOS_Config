{ pkgs, ... }:

{
  # Node.js toolchain. There is no Home Manager `programs.nodejs` module, so the
  # package goes in directly; it ships node, npm and npx in one derivation.
  #
  # npx is the reason this is here rather than in a per-project dev shell: the
  # MCP servers declared in ~/Projects/Deckbound/.mcp.json are launched by Claude
  # Code as `npx -y <package>`, and Claude Code resolves that against the plain
  # user PATH, not inside `nix develop`. So it has to be in the profile.
  home.packages = with pkgs; [
    nodejs
  ];
}
