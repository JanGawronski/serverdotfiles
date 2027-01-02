{
  age = {
    identityPaths = [ "/etc/age/key.txt" ];
    secrets = {
      serverdotfiles-github-credentials = {
        file = ./../secrets/serverdotfiles-github-credentials.age;
        mode = "0440";
        group = "users";
      };
      root-password.file = ./../secrets/root-password.age;
      user-password.file = ./../secrets/user-password.age;
      matman-password.file = ./../secrets/matman-password.age;
      guest-password.file = ./../secrets/guest-password.age;
      musicbot = {
        file = ./../secrets/musicbot.age;
        mode = "400";
        owner = "musicbot";
        group = "musicbot";
      };
      matrix-livekit-key = {
        file = ./../secrets/matrix-livekit-key.age;
        mode = "0400";
      };
      matrix-registration-shared-secret = {
        file = ./../secrets/matrix-registration-shared-secret.age;
        mode = "0400";
        owner = "matrix-synapse";
        group = "matrix-synapse";
      };
      onlyoffice-nonce = {
        file = ./../secrets/onlyoffice-nonce.age;
        mode = "0440";
        group = "onlyoffice";
      };
      onlyoffice-jwt = {
        file = ./../secrets/onlyoffice-jwt.age;
        mode = "0440";
        group = "onlyoffice";
      };
      familytree-jwt = {
        file = ./../secrets/familytree-jwt.age;
        mode = "0400";
        owner = "familytree";
        group = "familytree";
      };
      mcp-password = {
        file = ./../secrets/mcp-password.age;
        mode = "0400";
      };
      gramps-mcp-password = {
        file = ./../secrets/gramps-mcp-password.age;
        mode = "0400";
      };
      quartus-license = {
        file = ./../secrets/quartus-license.age;
        mode = "0440";
        owner = "user";
        group = "users";
      };
    };
  };
}
