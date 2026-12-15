{ config, inputs, ... }:
{
  imports = [ inputs.liodon.nixosModules.document-worker ];

  sops.secrets."liodon-ocr.env" = {
    sopsFile = ../../../secrets/liodon-ocr.env;
    format = "dotenv";
    # Only used through systemd's EnvironmentFile, which is read as root.
    restartUnits = [
      "docling-serve.service"
      "liodon-document-worker.service"
    ];
  };

  services.liodon-document-worker = {
    enable = true;
    environmentFile = config.sops.secrets."liodon-ocr.env".path;
    s3Region = "garage";
    objectStoreEndpoint = "https://s3.liodon.io";
    filesBucket = "files";
    docling.numWorkers = 2;
    # rocm.gfxVersion = "11.0.0";
  };
}
