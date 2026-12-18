{
  programs.starship = {
    enable = true;
    enableFishIntegration = true;
    enableTransience = true;
    settings = {
      add_newline = false;
      format = "$directory$sudo$git_branch$line_break$character";
      directory = {
        format = "[$path ]($style)([$read_only ]($read_only_style))";
        style = "fg:#FFFFFF";
        truncation_length = 10;
        truncation_symbol = "…/";
        read_only = "read only";
        read_only_style = "red";
      };
      git_branch = {
        symbol = " ";
        format = "[$symbol$branch ]($style)";
      };
      cmd_duration = {
        min_time = 100;
        show_milliseconds = true;
        format = "[Took $duration ]($style)";
      };
      sudo = {
        format = "[sudo cached ]($style)";
        disabled = false;
      };
      status = {
        format = "[\\[$common_meaning$signal_name$maybe_int\\] ]($style)";
        disabled = false;
      };
    };
  };
}
