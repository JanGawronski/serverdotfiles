{
  config,
  lib,
  pkgs,
  ...
}:
let
  domain = "mcp.jarzab.net.pl";
  port = 8091;
  homeDir = "/var/lib/mcp";
  dataDir = "/srv/data/public/mcp";

  mcp-auth-proxy = pkgs.buildGoModule (finalAttrs: {
    pname = "mcp-auth-proxy";
    version = "2.11.1";

    src = pkgs.fetchFromGitHub {
      owner = "sigbit";
      repo = "mcp-auth-proxy";
      tag = "v${finalAttrs.version}";
      hash = "sha256-0wwKx5GCmm+YNwYwR1PlMgbs/pQ6GHK++BUox9PTmPI=";
    };

    vendorHash = "sha256-ZLTYtWSBY7F6VqQCY5dyMmPvvZmjeD3Z/I4pihu4OLM=";

    postInstall = ''
      if [ -f "$out/bin/v2" ] && [ ! -e "$out/bin/mcp-auth-proxy" ]; then
        mv "$out/bin/v2" "$out/bin/mcp-auth-proxy"
      fi
    '';
  });

  grampsMcpSource = pkgs.runCommand "gramps-mcp-source" { } ''
    mkdir -p "$out"
    cp -r ${
      pkgs.fetchFromGitHub {
        owner = "cabout-me";
        repo = "gramps-mcp";
        rev = "e382816b69ed223100889ed4bdf991ddd606bdcf";
        hash = "sha256-rJic0ya0mB9YTU2HRQNl8DjO8EOeT/njqAppgUQZXuc=";
      }
    }/. "$out/"
    chmod -R u+w "$out"
    install -m 0644 ${./gramps-mcp/server.py} "$out/src/gramps_mcp/server.py"
    install -m 0644 ${./gramps-mcp/client.py} "$out/src/gramps_mcp/client.py"
    install -m 0644 ${./gramps-mcp/family_params.py} \
      "$out/src/gramps_mcp/models/parameters/family_params.py"
    install -m 0644 ${./gramps-mcp/note_params.py} "$out/src/gramps_mcp/models/parameters/note_params.py"
  '';

  grampsMcpSdk = pkgs.python3Packages.buildPythonPackage {
    pname = "mcp";
    version = "1.30.0";
    format = "wheel";
    src = pkgs.fetchurl {
      url = "https://files.pythonhosted.org/packages/f5/f4/e58bc33317c92a0203664daaf00bf6f41166cc0149e5d6870a03f7cd004a/mcp-1.30.0-py3-none-any.whl";
      hash = "sha256-Zm7bUAlQPhBHydYDRqdW+UsmHwXMJiXyPUHHKP/EhNA=";
    };
    dependencies = with pkgs.python3Packages; [
      anyio
      httpx
      (builtins.getAttr "httpx-sse" pkgs.python3Packages)
      jsonschema
      pydantic
      pyjwt
      cryptography
      (builtins.getAttr "pydantic-settings" pkgs.python3Packages)
      (builtins.getAttr "python-multipart" pkgs.python3Packages)
      (builtins.getAttr "sse-starlette" pkgs.python3Packages)
      starlette
      (builtins.getAttr "typing-extensions" pkgs.python3Packages)
      (builtins.getAttr "typing-inspection" pkgs.python3Packages)
      uvicorn
    ];
    pythonImportsCheck = [ "mcp.server.fastmcp" ];
  };

  grampsMcpPython = pkgs.python3.withPackages (
    ps: with ps; [
      fastapi
      httpx
      markdownify
      grampsMcpSdk
      pydantic
      pyjwt
      python-dotenv
      uvicorn
    ]
  );

  grampsMcpAuthData = "/opt/gramps-mcp/auth-data";

  mcpPackages = with pkgs; [
    bashInteractive
    coreutils
    findutils
    gnugrep
    gnused
    gawk
    diffutils
    patch
    which
    file
    tree
    less
    rsync
    acl
    attr
    gnutar
    gzip
    bzip2
    xz
    zstd
    zip
    unzip
    ripgrep
    fd
    jq
    yq-go
    sqlite
    git
    gh
    curl
    wget
    httpie
    dnsutils
    iproute2
    iputils
    netcat-openbsd
    socat
    nmap
    openssl
    openssh
    gnupg
    age
    sops
    procps
    psmisc
    util-linux
    lsof
    strace
    sysstat
    htop
    ncdu
    dust
    btrfs-progs
    config.nix.package
    nixfmt
    statix
    deadnix
    nixd
    nix-tree
    nix-diff
    nix-output-monitor
    nvd
    nixos-option
    nix-prefetch-git
    nix-prefetch-github
    nurl
    nodejs_24
    typescript
    python3
    uv
    ruff
    go
    gcc
    gnumake
    cmake
    pkg-config
    shellcheck
    shfmt
    hyperfine
    rustc
    cargo
    clippy
    rustfmt
    rust-analyzer
    cargo-nextest
    cargo-edit
    cargo-deny
    cargo-audit
    cargo-machete
    cargo-outdated
    cargo-bloat
    cargo-insta
    mold
    clang
    lld
    gdb
    lldb
    sccache
  ];
in
{
  users.groups.mcp = { };
  users.users.mcp = {
    isSystemUser = true;
    group = "mcp";
    home = homeDir;
    createHome = true;
    shell = pkgs.bashInteractive;
    packages = mcpPackages;
  };

  systemd.tmpfiles.rules = [
    "d /srv/data/public 0777 root root -"
    "d ${dataDir} 0777 mcp mcp -"
    "d ${homeDir} 0700 mcp mcp -"
    "d ${homeDir}/auth-proxy 0700 mcp mcp -"
    "d ${homeDir}/.claude-server-commander 0700 mcp mcp -"
    "d ${grampsMcpAuthData} 0700 gramps-mcp gramps-mcp -"
    "Z ${grampsMcpAuthData} 0700 gramps-mcp gramps-mcp -"
  ];

  users.groups.gramps-mcp = { };
  users.users.gramps-mcp = {
    isSystemUser = true;
    group = "gramps-mcp";
    home = "/var/lib/gramps-mcp";
    createHome = true;
  };

  systemd.services.gramps-mcp = {
    description = "Gramps Web MCP server";
    wantedBy = [ "multi-user.target" ];
    after = [ "network-online.target" ];
    wants = [ "network-online.target" ];

    environment = {
      HOME = "/var/lib/gramps-mcp";
      PYTHONDONTWRITEBYTECODE = "1";
      PYTHONUNBUFFERED = "1";
    };

    serviceConfig = {
      User = "gramps-mcp";
      Group = "gramps-mcp";
      StateDirectory = "gramps-mcp";
      StateDirectoryMode = "0700";
      WorkingDirectory = "${grampsMcpSource}";
      EnvironmentFile = "/opt/gramps-mcp/.env";
      ExecStart = "${grampsMcpPython}/bin/python -m src.gramps_mcp.server";
      Restart = "on-failure";
      RestartSec = "5s";

      NoNewPrivileges = true;
      PrivateTmp = true;
      ProtectSystem = "strict";
      ProtectHome = true;
      ProtectKernelTunables = true;
      ProtectKernelModules = true;
      ProtectControlGroups = true;
      RestrictSUIDSGID = true;
      LockPersonality = true;
      RestrictAddressFamilies = [
        "AF_INET"
        "AF_INET6"
      ];
    };
  };

  systemd.services.gramps-mcp-auth = {
    description = "OAuth proxy for Gramps Web MCP";
    wantedBy = [ "multi-user.target" ];
    after = [
      "network-online.target"
      "gramps-mcp.service"
    ];
    wants = [ "network-online.target" ];
    requires = [ "gramps-mcp.service" ];
    restartTriggers = [ config.age.secrets.gramps-mcp-password.file ];

    environment = {
      HOME = "/var/lib/gramps-mcp";
      EXTERNAL_URL = "https://gramps-mcp.jarzab.net.pl";
      NO_AUTO_TLS = "true";
      DATA_PATH = grampsMcpAuthData;
    };

    serviceConfig = {
      User = "gramps-mcp";
      Group = "gramps-mcp";
      StateDirectory = "gramps-mcp";
      StateDirectoryMode = "0700";
      EnvironmentFile = config.age.secrets.gramps-mcp-password.path;
      ExecStart = "${mcp-auth-proxy}/bin/mcp-auth-proxy --listen 127.0.0.1:8765 -- http://127.0.0.1:18000";
      Restart = "on-failure";
      RestartSec = "5s";

      NoNewPrivileges = true;
      PrivateTmp = true;
      ProtectSystem = "strict";
      ProtectHome = true;
      ReadWritePaths = [ grampsMcpAuthData ];
    };
  };

  systemd.services.mcp = {
    description = "MCP Auth Proxy wrapping Desktop Commander shell server";
    unitConfig.RequiresMountsFor = [ "/srv/data" ];
    bindsTo = [ "srv-data.mount" ];
    wantedBy = [ "multi-user.target" ];
    after = [ "network-online.target" ];
    wants = [ "network-online.target" ];
    restartTriggers = [ config.age.secrets.mcp-password.file ];

    path = mcpPackages;

    environment = {
      HOME = homeDir;
      NIX_PATH = "nixpkgs=${pkgs.path}";
      NPM_CONFIG_CACHE = "${homeDir}/.npm";
      RUST_SRC_PATH = "${pkgs.rustPlatform.rustLibSrc}";
      EXTERNAL_URL = "https://${domain}";
      NO_AUTO_TLS = "true";
      DATA_PATH = "${homeDir}/auth-proxy";
    };

    serviceConfig = {
      User = "mcp";
      Group = "mcp";
      WorkingDirectory = dataDir;

      EnvironmentFile = config.age.secrets.mcp-password.path;

      ExecStart = "${mcp-auth-proxy}/bin/mcp-auth-proxy --listen 127.0.0.1:${toString port} -- ${pkgs.nodejs_24}/bin/npx -y @wonderwhy-er/desktop-commander@0.3.6";

      Restart = "on-failure";
      RestartSec = "5s";

      NoNewPrivileges = true;
      PrivateTmp = true;
      ProtectSystem = "strict";
      ProtectHome = true;
      ReadWritePaths = [
        homeDir
        dataDir
      ];
    };
  };

  services.nginx.virtualHosts."${domain}" = {
    enableACME = true;
    forceSSL = true;
    locations."/" = {
      proxyPass = "http://127.0.0.1:${toString port}";
      recommendedProxySettings = false;
      extraConfig = ''
        proxy_http_version 1.1;
        proxy_buffering off;
        proxy_read_timeout 1h;
        proxy_send_timeout 1h;
        proxy_set_header Connection "";
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
        proxy_set_header X-Forwarded-Host $host;
        proxy_set_header X-Forwarded-Server $host;
      '';
    };
  };

  services.nginx.virtualHosts."gramps-mcp.jarzab.net.pl" = {
    enableACME = true;
    forceSSL = true;
    locations."/" = {
      proxyPass = "http://127.0.0.1:8765";
      recommendedProxySettings = false;
      extraConfig = ''
        proxy_http_version 1.1;
        proxy_buffering off;
        proxy_buffer_size 32k;
        proxy_buffers 8 32k;
        proxy_busy_buffers_size 64k;
        proxy_read_timeout 1h;
        proxy_send_timeout 1h;
        proxy_set_header Connection "";
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
        proxy_set_header X-Forwarded-Host $host;
        proxy_set_header X-Forwarded-Server $host;
      '';
    };
  };

  security.acme.acceptTerms = true;
}
