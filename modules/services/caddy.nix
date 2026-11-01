{ config, pkgs, ... }:

{
  sops = {
    secrets."cloudflare/zones/psoder.net/dns/api_token" = { };

    templates = {
      "caddy_env".content = ''
        CF_API_TOKEN=${config.sops.placeholder."cloudflare/zones/psoder.net/dns/api_token"}
      '';
    };
  };

  services.caddy = {
    enable = true;
    package = pkgs.caddy.withPlugins {
      plugins = [
        "github.com/caddy-dns/cloudflare@v0.2.4"
      ];
      hash = "sha256-tubXIDCJnO2mvdnPlZclwDhNGaeeYLSt7lnni3+pXDo=";
    };
    environmentFile = config.sops.templates."caddy_env".path;
  };
}
