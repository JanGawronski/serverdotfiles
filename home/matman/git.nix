{
  programs.git = {
    enable = true;
    settings = {
      user = {
        name = "Mateusz Jarząb";
        email = "matmanalt@gmail.com";
      };
      init.defaultBranch = "master";
      credential = {
        helper = [
          "!f() { [ \"$1\" = get ] && git credential-store --file /run/agenix/serverdotfiles-github-credentials get; exit 0; }; f"
          "cache --timeout=3600"
        ];
        useHttpPath = true;
      };
    };
  };
}
