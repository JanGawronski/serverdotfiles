{ config, ... }: {
  programs.quartus = {
    enable = true;
    supportedDevices = [
      "Agilex 3"
      "Agilex 5"
      "Agilex 7"
    ];
    withQuesta = true;
    withQuartusIQ = true;
    withRiscFree = true;
    licenseFile = config.age.secrets.quartus-license.path;
  };
}
