{ config, lib, pkgs, ... }:

{
  # Ensure NetworkManager is enabled for the dispatcher script to work
  networking.networkmanager.enable = true;

  # Enable Samba service permanently with subnet restrictions
  services.samba = {
    enable = true;
    settings = {
      global = {
        "workgroup" = "WORKGROUP";
        "server string" = "NixOS Laptop";
        "netbios name" = "nixos-laptop";
        "security" = "user";
        
        # Allow access only from the home subnet and localhost, deny everything else
        "hosts allow" = "192.168.1. 127.0.0.1";
        "hosts deny" = "0.0.0.0/0";
      };
      homes = {
        "comment" = "Home Directories";
        "browseable" = "yes";
        "read only" = "no";
        "create mask" = "0700";
        "directory mask" = "0700";
      };
    };
  };

  # Network discovery service (WSD) for Windows Explorer visibility. The unit
  # has to exist for the dispatcher script below to be able to start it, so it
  # is enabled but kept out of multi-user.target — nothing runs until a Wi-Fi
  # connection comes up on the home SSID.
  services.samba-wsdd = {
    enable = true;
    openFirewall = true;
  };

  systemd.services.samba-wsdd.wantedBy = lib.mkForce [ ];

  # Open standard ports for Samba and network discovery
  networking.firewall.allowedTCPPorts = [ 445 139 ];
  networking.firewall.allowedUDPPorts = [ 137 138 ];

  # NetworkManager dispatcher script to toggle WSD visibility based on active Wi-Fi SSID
  networking.networkmanager.dispatcherScripts = [
    {
      # NetworkManager-dispatcher runs with a PATH of just iproute2, util-linux
      # and coreutils, so nmcli, grep and systemctl are all addressed by store
      # path. The unit is `samba-wsdd`, not `wsdd` — the short name does not
      # exist and every invocation used to fail with "Unit not found".
      source = pkgs.writeShellScript "samba-home-switch" ''
        action="$2"

        # Fetch the active Wi-Fi SSID
        current_ssid=$(${pkgs.networkmanager}/bin/nmcli -t -f active,ssid dev wifi \
          | ${pkgs.gnugrep}/bin/grep '^yes' | ${pkgs.coreutils}/bin/cut -d: -f2)
        home_ssid="Livebox-B210"

        if [ "$current_ssid" = "$home_ssid" ]; then
          if [ "$action" = "up" ]; then
            ${pkgs.systemd}/bin/systemctl start samba-wsdd.service
          fi
        else
          if [ "$action" = "down" ] || [ "$action" = "up" ]; then
            ${pkgs.systemd}/bin/systemctl stop samba-wsdd.service
          fi
        fi
      '';
    }
  ];
}