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
  ];

  systemd.services.mcp = {
    description = "MCP Auth Proxy wrapping Desktop Commander shell server";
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

  security.acme.acceptTerms = true;
}
