{ pkgs, drzewo-rodziny, ... }:

let
  grampsWebFrontend = pkgs.buildNpmPackage {
    pname = "gramps-web-jarzab";
    version = "26.11.3";
    src = drzewo-rodziny;
    npmDepsHash = "sha256-Z79tRI2BnvbEIL5kEjRuE0WoyZ+fEj1DLjDHIqzO9Ys=";
    makeCacheWritable = true;
    npmBuildScript = "build";
    installPhase = ''
      runHook preInstall
      cp -r dist $out
      runHook postInstall
    '';
  };

  grampsConfig = pkgs.writeText "gramps-config.cfg" ''
    import os

    TREE = "Rod_Jarzabow"
    SECRET_KEY = "super-secret-key-jarzab-genealogy"
    USER_DB_URI = "sqlite:////var/lib/familytree/data/users.sqlite"
    STATIC_PATH = "${grampsWebFrontend}"
    MEDIA_BASE_DIR = "/var/lib/familytree"
    BASE_URL = "http://localhost:5050/"
    SEARCH_INDEX_DB_URI = "sqlite:////var/lib/familytree/data/indexdir/search_index.db"
    PROXY_FIX_X_FOR = 1

    # --- AI Assistant Configuration (Google Gemini) ---
    LLM_MODEL = "google:gemini-3.1-flash-lite-preview"
    LLM_ALLOW_WRITE_PROPOSALS = True
    LLM_VISION = True

    env_path = "/var/lib/familytree/data/.env"
    if os.path.exists(env_path):
        with open(env_path, "r", encoding="utf-8") as f:
            for line in f:
                line = line.strip()
                if line and not line.startswith("#") and "=" in line:
                    key, val = line.split("=", 1)
                    os.environ[key.strip()] = val.strip("'\" ")
  '';

  familytreeStart = pkgs.writeShellScript "familytree-start" ''
    set -euo pipefail

    mkdir -p /var/lib/familytree/{data,media,.local/share/gramps/gramps60/plugins}

    ln -sfn ${drzewo-rodziny}/backend/gramps-plugins/degreesofseparation.gpr.py \
      /var/lib/familytree/.local/share/gramps/gramps60/plugins/degreesofseparation.gpr.py
    ln -sfn ${drzewo-rodziny}/backend/gramps-plugins/degreesofseparation.py \
      /var/lib/familytree/.local/share/gramps/gramps60/plugins/degreesofseparation.py

    if [ ! -x /var/lib/familytree/venv/bin/python3 ]; then
      ${pkgs.python3}/bin/python3 -m venv /var/lib/familytree/venv
      /var/lib/familytree/venv/bin/python3 -m pip install --no-cache-dir \
        "gramps-webapi==3.26.0" "waitress" "pydantic-ai-slim[google]"
    fi

    SITE_PACKAGES="$(/var/lib/familytree/venv/bin/python3 -c 'import site; print(site.getsitepackages()[0])')"
    PATCH_FILE="${drzewo-rodziny}/backend/patches/gramps-webapi-3.26.0.patch"
    if ${pkgs.patch}/bin/patch -d "$SITE_PACKAGES" -p1 --dry-run -N -s < "$PATCH_FILE" >/dev/null 2>&1; then
      ${pkgs.patch}/bin/patch -d "$SITE_PACKAGES" -p1 -N < "$PATCH_FILE"
    fi

    if [ -f /var/lib/familytree/data/.env ]; then
      set -a
      # shellcheck disable=SC1091
      source /var/lib/familytree/data/.env
      set +a
    fi

    export PYTHONPATH="${drzewo-rodziny}/backend:''${PYTHONPATH:-}"
    export GRAMPSWEB_CONFIG="${grampsConfig}"

    exec ${pkgs.nix}/bin/nix-shell -p gramps gtk3 --run \
      "/var/lib/familytree/venv/bin/python3 -m gramps_webapi --config ${grampsConfig} run --host 0.0.0.0 --port ''${PORT:-5050} --use-wsgi"
  '';
in
{
  users.groups.familytree = { };

  users.users.familytree = {
    isSystemUser = true;
    group = "familytree";
    home = "/var/lib/familytree";
    createHome = true;
    description = "Gramps Web service user";
  };

  # Allow nginx to serve /var/lib/familytree/media/ directly
  users.users.nginx.extraGroups = [ "familytree" ];

  systemd.tmpfiles.rules = [
    "d /var/lib/familytree 0750 familytree familytree -"
    "d /var/lib/familytree/data 0750 familytree familytree -"
    "d /var/lib/familytree/media 0750 familytree familytree -"
  ];

  systemd.services.familytreewebsite = {
    description = "Drzewo Genealogiczne Rodziny Jarząb";
    wantedBy = [ "multi-user.target" ];
    after = [ "network.target" ];
    path = [
      pkgs.nix
      pkgs.bash
      pkgs.gramps
      pkgs.gtk3
      pkgs.python3
      pkgs.patch
      pkgs.coreutils
    ];
    serviceConfig = {
      Type = "simple";
      User = "familytree";
      Group = "familytree";
      WorkingDirectory = "/var/lib/familytree";
      ExecStart = "${familytreeStart}";
      Restart = "always";
      RestartSec = "10s";
      Environment = [
        "PORT=5050"
        "HOME=/var/lib/familytree"
        "NIX_PATH=nixpkgs=flake:nixpkgs:/nix/var/nix/profiles/per-user/root/channels"
      ];

      # Sandboxing & OPSEC Hardening
      ProtectHome = true;
      ProtectSystem = "strict";
      ReadWritePaths = [
        "/var/lib/familytree"
        "/tmp"
      ];
      PrivateTmp = true;
      NoNewPrivileges = true;
      ProtectKernelTunables = true;
      ProtectControlGroups = true;
      RestrictRealtime = true;
      RestrictSUIDSGID = true;
    };
  };

  services.nginx.virtualHosts."rodzina.jarzab.net.pl" = {
    enableACME = true;
    forceSSL = true;
    locations."/media/" = {
      alias = "/var/lib/familytree/media/";
    };
    locations."/" = {
      proxyPass = "http://127.0.0.1:5050";
      proxyWebsockets = true;
      recommendedProxySettings = true;
      extraConfig = ''
        proxy_read_timeout 600s;
        proxy_send_timeout 600s;
      '';
    };
  };

  security.acme.acceptTerms = true;
}
