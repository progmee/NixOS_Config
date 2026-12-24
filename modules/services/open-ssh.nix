{ config, pkgs, ... }:

{
  # Enable OpenSSH server daemon
  services.openssh.enable = true;
}