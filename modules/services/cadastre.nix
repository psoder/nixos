{ config, pkgs, ... }:

{
  users.users.cadastre = {
    isSystemUser = true;
    group = "cadastre";
    home = "/var/lib/garage";
    createHome = false;
  };

  users.groups.cadastre = { };

  sops = {
    secrets."cloudflare/tunnels/cadastre/token" = {
      owner = "root";
      mode = "0400";
    };
    secrets."liodon/cadastre/rpc_secret" = { };
    secrets.cadastre-default-credentials = {
      sopsFile = ../../secrets/cadastre.env;
      format = "dotenv";
    };
  };

  services.garage = {
    enable = true;
    package = pkgs.garage_2;

    settings = {
      metadata_dir = "/var/lib/garage/meta";
      data_dir = [
        {
          path = "/srv/cadastre/data";
          capacity = "500G";
        }
      ];

      db_engine = "lmdb";
      replication_factor = 1;

      rpc_bind_addr = "[::]:3901";
      rpc_secret_file = "/run/credentials/garage.service/rpc_secret";
      allow_world_readable_secrets = true;

      s3_api = {
        s3_region = "garage";
        api_bind_addr = "[::]:3900";
        root_domain = "cadastre.liodon.io";
        public_endpoint = "https://cadastre.liodon.io";
      };
    };
  };

  systemd.services.garage.serviceConfig = {
    User = "cadastre";
    Group = "cadastre";
    LoadCredential = "rpc_secret:${config.sops.secrets."liodon/cadastre/rpc_secret".path}";
    EnvironmentFile = config.sops.secrets.cadastre-default-credentials.path;
  };

  systemd.tmpfiles.rules = [
    "d /srv/cadastre/data 0750 cadastre cadastre -"
  ];

  # cloudflared service does not support tunnel-tokens
  systemd.services.cloudflare-tunnel-cadastre = {
    description = "Cloudflare Tunnel - cadastre";
    wantedBy = [ "multi-user.target" ];
    after = [
      "network-online.target"
      "garage.service"
    ];
    wants = [
      "network-online.target"
      "garage.service"
    ];

    serviceConfig = {
      ExecStart = ''
        ${pkgs.cloudflared}/bin/cloudflared tunnel \
          --no-autoupdate \
          run \
          --token-file=%d/tunnel-token
      '';

      Restart = "on-failure";
      RestartSec = "5s";
      TimeoutStopSec = "30s";

      LoadCredential = [
        "tunnel-token:${config.sops.secrets."cloudflare/tunnels/cadastre/token".path}"
      ];

      DynamicUser = true;
      NoNewPrivileges = true;
      CapabilityBoundingSet = "";
      AmbientCapabilities = "";

      ProtectSystem = "strict";
      ProtectHome = true;
      PrivateTmp = true;
      PrivateDevices = true;

      ProtectKernelTunables = true;
      ProtectKernelModules = true;
      ProtectKernelLogs = true;
      ProtectControlGroups = true;
      ProtectClock = true;
      ProtectHostname = true;

      ProtectProc = "invisible";
      ProcSubset = "pid";
      RestrictNamespaces = true;
      RestrictSUIDSGID = true;
      RestrictRealtime = true;
      LockPersonality = true;
      MemoryDenyWriteExecute = true;
      RemoveIPC = true;

      RestrictAddressFamilies = [
        "AF_UNIX"
        "AF_INET"
        "AF_INET6"
      ];

      UMask = "0077";
      SystemCallArchitectures = "native";
    };
  };
}
