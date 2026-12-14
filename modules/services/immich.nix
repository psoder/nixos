{ ... }:

{
  users = {
    users.immich = {
      isSystemUser = true;
      linger = true;
      group = "immich";
      extraGroups = [ "media" ];
    };

    groups.media = { };
    groups.immich = { };
  };

  services.immich = {
    enable = true;
    port = 2283;
    host = "0.0.0.0";
    mediaLocation = "/var/lib/immich";
  };

  services.caddy.virtualHosts."photos.psoder.net" = {
    extraConfig = ''
      tls {
      	dns cloudflare {env.CF_API_TOKEN}
      }

      reverse_proxy 127.0.0.1:2283
    '';
  };
}
