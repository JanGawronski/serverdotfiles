{ pkgs, ... }:
let
  idleTimeoutSeconds = 3600; # 1 hour

  enshroudedWake = pkgs.writers.writePython3 "enshrouded-wake" {
    flakeIgnore = [ "E501" ];
  } ''
    import select
    import socket
    import subprocess
    import sys
    import time

    PORTS = [15637, 15636]
    SYSTEMCTL = "${pkgs.systemd}/bin/systemctl"


    def bind_sockets():
        socks = []
        for port in PORTS:
            for attempt in range(20):
                s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
                s.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
                try:
                    s.bind(("0.0.0.0", port))
                    socks.append((port, s))
                    break
                except OSError as e:
                    s.close()
                    if attempt == 19:
                        raise e
                    time.sleep(0.5)
        return socks


    def main():
        socks = bind_sockets()
        sock_map = {s: port for port, s in socks}
        print(f"Listening for UDP connection attempts on ports {PORTS}...", flush=True)

        readable, _, _ = select.select(list(sock_map.keys()), [], [])
        trigger_sock = readable[0]
        trigger_port = sock_map[trigger_sock]
        try:
            _, addr = trigger_sock.recvfrom(4096)
        except OSError:
            addr = ("unknown", 0)

        for _, s in socks:
            s.close()

        print(
            f"Connection attempt from {addr[0]}:{addr[1]} on UDP/{trigger_port}. "
            "Starting enshroudedserver.service...",
            flush=True,
        )
        subprocess.run([SYSTEMCTL, "start", "--no-block", "enshroudedserver.service"], check=True)


    if __name__ == "__main__":
        sys.exit(main())
  '';

  enshroudedIdle = pkgs.writers.writePython3 "enshrouded-idle" {
    flakeIgnore = [ "E501" ];
  } ''
    import re
    import selectors
    import signal
    import subprocess
    import sys
    import time

    IDLE_TIMEOUT = ${toString idleTimeoutSeconds}
    JOURNALCTL = "${pkgs.systemd}/bin/journalctl"
    SYSTEMCTL = "${pkgs.systemd}/bin/systemctl"
    ACTIVE_MACHINE_RE = re.compile(r"\bm#[1-9]\d*\(")

    running = True


    def handle_signal(_signum, _frame):
        global running
        running = False


    def main():
        global running
        signal.signal(signal.SIGTERM, handle_signal)
        signal.signal(signal.SIGINT, handle_signal)

        last_active = time.monotonic()
        proc = subprocess.Popen(
            [JOURNALCTL, "-u", "enshroudedserver.service", "-f", "-n", "0", "-o", "cat"],
            stdout=subprocess.PIPE,
            stderr=subprocess.DEVNULL,
            text=True,
            bufsize=1,
        )

        sel = selectors.DefaultSelector()
        sel.register(proc.stdout, selectors.EVENT_READ)

        print(f"Monitoring enshroudedserver.service (idle timeout: {IDLE_TIMEOUT}s)...", flush=True)

        try:
            while running:
                events = sel.select(timeout=15.0)
                now = time.monotonic()

                for key, _ in events:
                    line = key.fileobj.readline()
                    if not line:
                        running = False
                        break
                    if ACTIVE_MACHINE_RE.search(line) or any(
                        p in line for p in (
                            "Added peer ",
                            "Session accepted with peer",
                            "[server] Add Player",
                        )
                    ):
                        last_active = now

                if running and (now - last_active >= IDLE_TIMEOUT):
                    print(
                        f"No player activity for {IDLE_TIMEOUT}s. "
                        "Stopping enshroudedserver.service...",
                        flush=True,
                    )
                    subprocess.run([SYSTEMCTL, "stop", "enshroudedserver.service"], check=False)
                    break
        finally:
            sel.close()
            proc.terminate()
            try:
                proc.wait(timeout=5)
            except subprocess.TimeoutExpired:
                proc.kill()


    if __name__ == "__main__":
        sys.exit(main())
  '';

  enshroudedStop = pkgs.writeShellScriptBin "enshrouded-stop" ''
    exec sudo ${pkgs.systemd}/bin/systemctl stop enshroudedserver.service
  '';

  enshroudedStart = pkgs.writeShellScriptBin "enshrouded-start" ''
    exec sudo ${pkgs.systemd}/bin/systemctl start enshroudedserver.service
  '';

  enshroudedStatus = pkgs.writeShellScriptBin "enshrouded-status" ''
    echo "=== Enshrouded Server ==="
    ${pkgs.systemd}/bin/systemctl status enshroudedserver.service --no-pager -n 10 || true
    echo ""
    echo "=== Enshrouded Wake Listener ==="
    ${pkgs.systemd}/bin/systemctl status enshrouded-wake.service --no-pager -n 5 || true
  '';
in
{
  users.groups.enshrouded = { };

  users.users.enshrouded = {
    isSystemUser = true;
    group = "enshrouded";
    home = "/var/lib/enshrouded";
    createHome = true;
  };

  environment.systemPackages = [
    enshroudedStop
    enshroudedStart
    enshroudedStatus
  ];

  security.sudo.extraRules = [
    {
      groups = [ "wheel" ];
      commands = [
        {
          command = "${pkgs.systemd}/bin/systemctl stop enshroudedserver.service";
          options = [ "NOPASSWD" ];
        }
        {
          command = "${pkgs.systemd}/bin/systemctl start enshroudedserver.service";
          options = [ "NOPASSWD" ];
        }
      ];
    }
  ];

  systemd.services.enshrouded-wake = {
    description = "Enshrouded On-Demand UDP Wake Listener";
    wantedBy = [ "multi-user.target" ];
    after = [ "network.target" ];
    conflicts = [ "enshroudedserver.service" ];
    serviceConfig = {
      Type = "simple";
      ExecStart = "${enshroudedWake}";
      Restart = "on-failure";
      RestartSec = "5s";
    };
  };

  systemd.services.enshrouded-idle = {
    description = "Enshrouded Inactivity Auto-Shutdown";
    bindsTo = [ "enshroudedserver.service" ];
    after = [ "enshroudedserver.service" ];
    serviceConfig = {
      Type = "simple";
      ExecStart = "${enshroudedIdle}";
      ExecStopPost = "${pkgs.writeShellScript "enshrouded-restart-wake" ''
        sleep 1
        if ! ${pkgs.systemd}/bin/systemctl is-active --quiet enshroudedserver.service; then
          ${pkgs.systemd}/bin/systemctl start --no-block enshrouded-wake.service
        fi
      ''}";
    };
  };

  systemd.services.enshroudedserver = {
    description = "Enshrouded Dedicated Server";
    after = [ "network.target" "enshrouded-wake.service" ];
    wants = [ "enshrouded-idle.service" ];
    environment = {
      HOME = "/var/lib/enshrouded";
      WINEPREFIX = "/var/lib/enshrouded/server/.wineprefix";
      WINEDLLOVERRIDES = "winmm=n,b;OnlineFix64=n,b";
    };
    serviceConfig = {
      Type = "simple";
      User = "enshrouded";
      Group = "enshrouded";
      WorkingDirectory = "/var/lib/enshrouded/server";
      ExecStart = "${pkgs.wineWow64Packages.stable}/bin/wine enshrouded_server.exe";
      KillSignal = "SIGINT";
      TimeoutStopSec = "30s";
      Restart = "on-failure";
      RestartSec = "10s";

      # Opsec / hardening
      NoNewPrivileges = true;
      PrivateTmp = true;
      ProtectHome = true;
      ProtectSystem = "strict";
      ReadWritePaths = [ "/var/lib/enshrouded" ];
      ProtectKernelTunables = true;
      ProtectKernelModules = true;
      ProtectControlGroups = true;
      RestrictSUIDSGID = true;
    };
  };
}
