{ pkgs, ... }: {
  services.home-assistant = {
    enable = true;
    configWritable = true;

    extraComponents = [
      "default_config"
      "tuya"
      "ffmpeg"
      "stream"
      "camera"
      "media_source"
      "met"
      "radio_browser"
      "mobile_app"
      "dhcp"
      "ssdp"
      "zeroconf"
    ];

    customComponents = with pkgs.home-assistant-custom-components; [
      localtuya
      tuya_local
    ];

    extraPackages =
      python3Packages: with python3Packages; [
        aiomqtt
        av
        pycryptodome
        tinytuya
      ];

    config = {
      default_config = { };
      http = {
        server_host = "0.0.0.0";
        server_port = 8123;
        use_x_forwarded_for = true;
        trusted_proxies = [
          "127.0.0.1"
          "::1"
        ];
      };
      homeassistant = {
        media_dirs = {
          local = "/srv/data/private/home-assistant/media";
        };
      };
      script = {
        kamera_ptz_ruch = {
          alias = "Kamera PTZ Ruch";
          mode = "restart";
          fields = {
            kierunek = {
              name = "Kierunek";
              required = true;
            };
          };
          sequence = [
            {
              action = "select.select_option";
              target.entity_id = "select.lsc_smart_solar_outdoor_ptz_camera_kamera_ptz_kierunek_2";
              data.option = "{{ kierunek }}";
            }
            { delay.milliseconds = 500; }
            {
              action = "button.press";
              target.entity_id = "button.lsc_smart_solar_outdoor_ptz_camera_ptz_stop";
            }
          ];
        };
      };
    };
  };

  systemd.services.home-assistant = {
    path = [ pkgs.ffmpeg ];
    # Waits for the data disk, but starts without it.
    unitConfig.WantsMountsFor = [ "/srv/data" ];
  };

  systemd.tmpfiles.rules = [
    "d /srv/data/private 0751 root root -"
    "d /srv/data/private/home-assistant 0750 hass hass -"
    "d /srv/data/private/home-assistant/media 0750 hass hass -"
    "L+ /var/lib/hass/media - - - - /srv/data/private/home-assistant/media"
  ];

  services.nginx.virtualHosts."home.jarzab.net.pl" = {
    enableACME = true;
    forceSSL = true;
    locations."/" = {
      proxyPass = "http://127.0.0.1:8123";
      proxyWebsockets = true;
      recommendedProxySettings = true;
    };
  };
}
