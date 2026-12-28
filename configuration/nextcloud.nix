{
  config,
  lib,
  options,
  pkgs,
  ...
}:
let
  onlyoffice-documentserver = pkgs.onlyoffice-documentserver.override {
    buildNpmPackage = pkgs.buildNpmPackage.override { nodejs = pkgs.nodejs_24; };
    callPackage =
      fn: args: pkgs.callPackage fn ({ nodejs-slim = pkgs.nodejs-slim_24; } // args);
  };

  onlyoffice-plugins-src = pkgs.fetchFromGitHub {
    owner = "ONLYOFFICE";
    repo = "onlyoffice.github.io";
    rev = "53d9921527a63fa05e4982cb8c8bf28fe8de0950";
    sparseCheckout = [
      "sdkjs-plugins/v1"
      "sdkjs-plugins/content/ai"
      "store/plugin"
    ];
    hash = "sha256-p8vE2AcEy94zz48GyK9VLWJy2jATtgONUDEt3zMiuEo=";
  };

  onlyoffice-documentserver-with-plugins = onlyoffice-documentserver.overrideAttrs (old: {
    installPhase = (old.installPhase or "") + ''
      rm -rf $out/var/www/onlyoffice/documentserver/sdkjs-plugins
      mkdir -p $out/var/www/onlyoffice/documentserver/sdkjs-plugins
      cp -r ${onlyoffice-plugins-src}/sdkjs-plugins/v1 $out/var/www/onlyoffice/documentserver/sdkjs-plugins/v1
      cp -r ${onlyoffice-plugins-src}/sdkjs-plugins/content/ai $out/var/www/onlyoffice/documentserver/sdkjs-plugins/ai
      cp -r ${onlyoffice-plugins-src}/store/plugin $out/var/www/onlyoffice/documentserver/sdkjs-plugins/marketplace
      chmod -R u+w $out/var/www/onlyoffice/documentserver/sdkjs-plugins
      for f in $out/var/www/onlyoffice/documentserver/sdkjs-plugins/{ai,marketplace}/*.html; do
        substituteInPlace "$f" --replace-quiet "https://onlyoffice.github.io/sdkjs-plugins/" "../"
      done
      echo '["ai", "marketplace"]' > $out/var/www/onlyoffice/documentserver/sdkjs-plugins/plugin-list-default.json
    '';
    passthru = (old.passthru or { }) // {
      fhs = pkgs.buildFHSEnv {
        name = "onlyoffice-wrapper";

        targetPkgs = p: [
          p.gcc-unwrapped.lib
          onlyoffice-documentserver-with-plugins
          onlyoffice-documentserver.fileconverter
        ];

        extraBuildCommands = ''
          mkdir -p $out/var/{lib/onlyoffice,www}
          cp -ar ${onlyoffice-documentserver-with-plugins}/var/www/* $out/var/www/
        '';

        extraBwrapArgs = [ "--bind var/lib/onlyoffice/ var/lib/onlyoffice/" ];
      };
    };
  });
in
{
  services.nginx.checkConfig.skips = options.services.nginx.checkConfig.skips.default ++ [
    "unanchored_regex"
    "proxy_pass_normalized"
    "proxy_set_header_redefinition"
  ];

  services.nextcloud = {
    enable = true;
    hostName = "cloud.jarzab.net.pl";
    https = true;
    package = pkgs.nextcloud35;
    maxUploadSize = "10G";
    database.createLocally = true;
    config.dbtype = "pgsql";
    extraApps = {
      onlyoffice = pkgs.nextcloud35Packages.apps.onlyoffice;
    };
    extraAppsEnable = true;
    appstoreEnable = true;
    settings = {
      default_phone_region = "PL";
      "overwrite.cli.url" = "https://cloud.jarzab.net.pl";
      allow_local_remote_servers = true;
      onlyoffice = {
        DocumentServerUrl = "https://office.jarzab.net.pl/";
        jwt_header = "Authorization";
      };
    };
  };

  services.onlyoffice = {
    enable = true;
    package = onlyoffice-documentserver-with-plugins;
    allowLocalConnections = true;
    enableExampleServer = true;
    examplePort = 8001;
    hostname = "office.jarzab.net.pl";
    port = 8000;
    securityNonceFile = config.age.secrets.onlyoffice-nonce.path;
    jwtSecretFile = config.age.secrets.onlyoffice-jwt.path;
    wopi = true;
  };

  services.nginx.virtualHosts."cloud.jarzab.net.pl" = {
    enableACME = true;
    forceSSL = true;
    locations."~ \\.php(?:$|/)".extraConfig = ''
      fastcgi_param HTTP_AUTHORIZATION $http_authorization;
    '';
  };
  services.nginx.virtualHosts."office.jarzab.net.pl" = {
    enableACME = true;
    forceSSL = true;
  };

  systemd.services.onlyoffice-docservice.restartTriggers = [
    config.age.secrets.onlyoffice-nonce.file
    config.age.secrets.onlyoffice-jwt.file
  ];
  systemd.services.onlyoffice-converter.restartTriggers = [
    config.age.secrets.onlyoffice-nonce.file
    config.age.secrets.onlyoffice-jwt.file
  ];

  systemd.services.nextcloud-onlyoffice-config = {
    description = "Configure OnlyOffice in Nextcloud";
    wantedBy = [ "multi-user.target" ];
    after = [
      "nextcloud-setup.service"
      "onlyoffice-docservice.service"
      "agenix.service"
    ];
    wants = [
      "nextcloud-setup.service"
      "onlyoffice-docservice.service"
      "agenix.service"
    ];
    path = [ pkgs.coreutils ];
    serviceConfig = {
      Type = "oneshot";
      User = "nextcloud";
      Group = "nextcloud";
      LoadCredential = [ "onlyoffice_jwt:${config.age.secrets.onlyoffice-jwt.path}" ];
      RemainAfterExit = false;
    };
    script = ''
      export OCC_BIN="${config.services.nextcloud.occ}/bin/nextcloud-occ"

      $OCC_BIN app:enable onlyoffice

      $OCC_BIN config:app:set onlyoffice DocumentServerUrl --value="https://office.jarzab.net.pl/"
      $OCC_BIN config:app:delete onlyoffice DocumentServerInternalUrl || true
      $OCC_BIN config:app:delete onlyoffice StorageUrl || true
      $OCC_BIN config:app:set onlyoffice jwt_header --value="Authorization"

      if [ -s "$CREDENTIALS_DIRECTORY/onlyoffice_jwt" ]; then
        JWT_SECRET="$(cat "$CREDENTIALS_DIRECTORY/onlyoffice_jwt")"
        $OCC_BIN config:app:set onlyoffice jwt_secret --value="$JWT_SECRET"
      fi

      $OCC_BIN onlyoffice:documentserver --check || true
    '';
  };

  users.users.nextcloud.extraGroups = [ "onlyoffice" ];

  security.acme.acceptTerms = true;
  systemd.services.onlyoffice-docservice.serviceConfig.ExecStartPre = lib.mkAfter [
    (pkgs.writeShellScript "onlyoffice-fontdir-fixup" ''
      ${pkgs.jq}/bin/jq '
        .FileConverter.converter.fontDir =
          "${config.services.onlyoffice.package.x2t-with-fonts-and-themes}/converter"
      ' /run/onlyoffice/config/production-linux.json \
        | ${pkgs.moreutils}/bin/sponge /run/onlyoffice/config/production-linux.json
    '')
  ];

}
