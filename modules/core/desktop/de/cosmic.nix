{
  core.desktop.de.cosmic = {
    nixos = {
      services.desktopManager.cosmic.enable = true;
    };

    homeManager = {
      host,
      config,
      lib,
      pkgs,
      ...
    }: let
      inherit (config.lib.stylix) colors;
      c = base: ''Some("#${colors.${base}}FF")'';
      # niri muscle memory; entries here override COSMIC's defaults binding-by-binding
      shortcuts = let
        s = mods: key: action: {inherit mods key action;};
        ws = map (n: [
          (s ["Super"] (toString n) "Workspace(${toString n})")
          (s ["Super" "Ctrl"] (toString n) "SendToWorkspace(${toString n})")
        ]) [1 2 3 4 5];
      in
        lib.flatten [
          (s ["Super"] "q" "Close")
          (s ["Super"] "h" "Focus(Left)")
          (s ["Super"] "j" "Focus(Down)")
          (s ["Super"] "k" "Focus(Up)")
          (s ["Super"] "l" "Focus(Right)")
          (s ["Super" "Shift"] "h" "SwitchOutput(Left)")
          (s ["Super" "Shift"] "l" "SwitchOutput(Right)")
          (s ["Shift" "Alt"] "h" "MoveToOutput(Left)")
          (s ["Shift" "Alt"] "l" "MoveToOutput(Right)")
          (s ["Super" "Ctrl"] "h" "Move(Left)")
          (s ["Super" "Ctrl"] "l" "Move(Right)")
          (s ["Super" "Ctrl"] "j" "Move(Down)")
          (s ["Super" "Ctrl"] "k" "Move(Up)")
          (s ["Super" "Ctrl"] "Left" "Move(Left)")
          (s ["Super" "Ctrl"] "Right" "Move(Right)")
          (s ["Super" "Ctrl"] "Down" "Move(Down)")
          (s ["Super" "Ctrl"] "Up" "Move(Up)")
          ws
          (s ["Super"] "v" "ToggleWindowFloating")
          # launcher + workspace overview live under System in cosmic-settings-config
          (s ["Super"] "o" "System(WorkspaceOverview)")
          (s ["Super"] "f" "Maximize")
          (s ["Super" "Shift"] "f" "Fullscreen")
          (s ["Super"] "w" "ToggleStacking")
          (s ["Super"] "r" "Resizing(Outwards)")
          (s ["Super" "Shift"] "r" "Resizing(Inwards)")
          # super+space opens the application library (like the removed panel button)
          (s ["Super"] "space" "System(AppLibrary)")
          (s ["Super"] "s" "System(Screenshot)")
          (s ["Super"] "x" "System(LogOut)")
          (s ["Super"] "m" "System(Mute)")
          (s ["Super"] "n" "Spawn(\"cosmic-settings network\")")
          (s ["Super" "Ctrl"] "b" "Spawn(\"cosmic-settings bluetooth\")")
          (s ["Super"] "c" "Spawn(\"cosmic-settings date-time\")")
          (s ["Super"] "t" "System(Terminal)")
          (s ["Super"] "b" "Spawn(\"${
            {
              zen = "zen-beta";
              helium = "helium";
              firefox = "firefox";
            }.${
              host.defaults.browser
            }
          }\")")
        ];
      custom =
        "{"
        + lib.concatStringsSep ", " (map ({
            mods,
            key,
            action,
          }: let
            modsRon = "[${lib.concatStringsSep ", " mods}]";
          in "(modifiers: ${modsRon}, key: \"${key}\"): ${action}")
          shortcuts)
        + "}";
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
      # same source of truth as the niri binds; XkbConfig has no serde defaults,
      # so all seven fields must be written
      xkbConfig = ''
        (
            rules: "",
            model: "pc104",
            layout: "${host.input.keyboard.layout}",
            variant: "",
            options: Some("terminate:ctrl_alt_bksp"),
            repeat_delay: ${toString host.input.keyboard.repeatDelay},
            repeat_rate: ${toString host.input.keyboard.repeatRate},
        )
      '';
      # numbered workspace pills replace the text Workspaces button (App library
      # stays reachable via the launcher bind); minimon covers cpu/ram usage
      panelWings = ''
        Some((
            [
                "io.github.crocodile.cosmic-ext-applet-workspace-icons",
            ],
            [
                "io.github.cosmic_utils.minimon-applet",
                "com.system76.CosmicAppletStatusArea",
                "com.system76.CosmicAppletTiling",
                "com.system76.CosmicAppletAudio",
                "com.system76.CosmicAppletBluetooth",
                "com.system76.CosmicAppletNetwork",
                "com.system76.CosmicAppletBattery",
                "com.system76.CosmicAppletNotifications",
                "com.system76.CosmicAppletPower",
            ],
        ))
      '';
      panelEntries = ''
        [
            "Panel",
        ]
      '';
      # cpu + memory only: panel draws exactly what content_order lists
      # (app.rs builds every ContentType it finds there)
      minimonOrder = "(order: [CpuUsage, MemoryUsage])";
    in {
      # third-party applets the panel references in panelWings
      home.packages = [
        pkgs.cosmic-ext-applet-workspace-icons
        pkgs.cosmic-ext-applet-minimon
      ];
      # stylix has no cosmic target: feed its palette into cosmic theme builders,
      # then activation compiles the Builder keys into the Theme entries apps read
      # cosmic components rewrite their config files at runtime (config daemon
      # replaces the symlink with a real file), so a switch must overwrite them
      # instead of colliding with stale .bak backups
      xdg.configFile =
        lib.mapAttrs (_: file: file // {force = true;})
        (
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
            "cosmic/com.system76.CosmicSettings.Shortcuts/v1/custom".text = custom;
            "cosmic/com.system76.CosmicComp/v1/autotile".text = "true";
            "cosmic/com.system76.CosmicComp/v1/autotile_behavior".text = "Global";
            "cosmic/com.system76.CosmicComp/v1/xkb_config".text = xkbConfig;
            "cosmic/com.system76.CosmicPanel/v1/entries".text = panelEntries;
            "cosmic/com.system76.CosmicPanel.Panel/v1/plugins_wings".text = panelWings;
            "cosmic/io.github.cosmic_utils.minimon-applet-panel/v1/content_order".text = minimonOrder;
          }
        );
      # dock dropped: launcher/overview/workspace pills cover it
      home.activation.cosmic-drop-dock = lib.hm.dag.entryAfter ["writeBoundary"] ''
        rm -rf "${config.xdg.configHome}/cosmic/com.system76.CosmicPanel.Dock"
      '';
      home.activation.cosmic-build-theme = lib.hm.dag.entryAfter ["writeBoundary"] ''
        XDG_CONFIG_HOME="${config.xdg.configHome}" ${lib.getExe' pkgs.cosmic-ext-ctl "cosmic-ctl"} build-theme > /dev/null
      '';
    };
  };
}
