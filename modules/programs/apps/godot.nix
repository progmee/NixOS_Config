{ config, pkgs, ... }:

{
  # Godot 4 editor. The bare `godot` attribute tracks the newest stable 4.x in
  # nixpkgs (4.7.1 on the current lock); the pinned `godot_4_5`, `godot_4_6` …
  # attributes stay available if a project ever has to be held on an older
  # engine. There is no Home Manager module, and the editor writes its own
  # settings under ~/.config/godot, so the package goes in directly.
  #
  # Export templates are deliberately not installed: they are a multi-GB
  # closure (`godotPackages.export-templates-bin`) that is only needed when
  # actually shipping a build, and the editor can fetch them on demand.
  home.packages = with pkgs; [
    godot
  ];
}
