{ config, pkgs, ... }:

let
  username = "progme";
  secretsPath = /. + "/home/${username}/.nixos-secrets.nix";

  secrets =
    if builtins.pathExists secretsPath
    then import secretsPath
    else throw "\n\nError: Secrets file not found!\nPlease create the .nixos-secrets.nix file in /home/${username}\n\n";
in
{
  # Enable and configure rclone via Home Manager.
  #
  # The module exists for exactly the problem the previous hand-written version
  # had: it installs ~/.config/rclone/rclone.conf as a real file with mode 600
  # through an `rclone-config` user service, instead of symlinking it out of the
  # Nix store. A store path is read-only, so every OAuth refresh ended with
  # "Failed to save config file" and the new token was dropped.
  #
  # It also owns the mount unit, which gets the mount point created up front and
  # a PATH that resolves the fusermount3 setuid wrapper in /run/wrappers/bin.
  programs.rclone = {
    enable = true;

    remotes.gdrive = {
      config = {
        type = "drive";
        scope = "drive";

        # This belongs in `secrets` (which reads a file at activation time and
        # keeps the value out of the world-readable store), but that needs the
        # token in a file of its own. Until then it comes from
        # ~/.nixos-secrets.nix, the same place as the Wi-Fi PSK.
        token = secrets.rclone-token;
      };

      # Mount the drive root — the attribute name is the path on the remote, so
      # "" means `gdrive:` itself.
      mounts."" = {
        enable = true;
        mountPoint = "${config.home.homeDirectory}/GoogleDrive";

        options = {
          # vfs-cache-mode = "full" is already applied by the module: files are
          # downloaded and kept locally, which is what makes them available
          # offline. Only the retention needs raising from the default.
          vfs-cache-max-age = "168h";

          # The mount point survives reboots with the cache still in it
          allow-non-empty = true;
        };
      };
    };
  };
}
