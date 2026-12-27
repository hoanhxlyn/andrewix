{
  core.desktop.de.cosmic = {
    nixos = {
      services.desktopManager.cosmic.enable = true;
    };

    homeManager = {
      config,
      lib,
      pkgs,
      ...
    }: let
      inherit (config.lib.stylix) colors;
      c = base: ''Some("#${colors.${base}}FF")'';
      # cosmic-ext-ctl predates the font fields of Theme, so write those keys ourselves
      fontKeys = mode: {
        "cosmic/com.system76.CosmicTheme.${mode}/v2/font".text = ''(family: "${config.stylix.fonts.sansSerif.name}")'';
        "cosmic/com.system76.CosmicTheme.${mode}/v2/mono_font".text = ''(family: "${config.stylix.fonts.monospace.name}")'';
      };
      builder = mode: let
        id = "cosmic/com.system76.CosmicTheme.${mode}.Builder/v2";
      in {
        "${id}/accent".text = c "base0D";
        "${id}/bg_color".text = c "base00";
        "${id}/primary_container_bg".text = c "base01";
        "${id}/secondary_container_bg".text = c "base02";
        "${id}/text_tint".text = c "base05";
        "${id}/neutral_tint".text = c "base05";
        "${id}/success".text = c "base0B";
        "${id}/warning".text = c "base09";
        "${id}/destructive".text = c "base08";
        "${id}/font".text = ''(family: "${config.stylix.fonts.sansSerif.name}")'';
        "${id}/mono_font".text = ''(family: "${config.stylix.fonts.monospace.name}")'';
      };
      wallpaper = ''
        (
            output: "all",
            source: Path("${config.stylix.image}"),
            rotation_frequency: 0,
        )
      '';
    in {
      # stylix has no cosmic target: feed its palette into cosmic theme builders,
      # then activation compiles the Builder keys into the Theme entries apps read
      xdg.configFile =
        builder "Dark"
        // builder "Light"
        // fontKeys "Dark"
        // fontKeys "Light"
        // {
          "cosmic/com.system76.CosmicTheme.Mode/v1/is_dark".text =
            lib.boolToString (config.stylix.polarity == "dark");
          "cosmic/com.system76.CosmicTheme.Mode/v1/auto_switch".text = "false";
          "cosmic/com.system76.CosmicBackground.Dark/v1/all".text = wallpaper;
          "cosmic/com.system76.CosmicBackground.Light/v1/all".text = wallpaper;
        };
      home.activation.cosmic-build-theme = lib.hm.dag.entryAfter ["writeBoundary"] ''
        XDG_CONFIG_HOME="${config.xdg.configHome}" ${lib.getExe' pkgs.cosmic-ext-ctl "cosmic-ctl"} build-theme > /dev/null
      '';
    };
  };
}
