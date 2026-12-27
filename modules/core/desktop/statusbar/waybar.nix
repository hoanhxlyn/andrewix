{
  inputs,
  self,
  ...
}: {
  core.desktop.statusbar.waybar = {
    homeManager = {
      pkgs,
      host,
      lib,
      config,
      ...
    }: let
      dndScript = pkgs.writers.writeFishBin "waybar-dnd" {
        makeWrapperArgs = ["--prefix" "PATH" ":" (pkgs.lib.makeBinPath [pkgs.coreutils])];
      } (builtins.readFile "${self}/scripts/waybar/dnd.fish");
      recordingScript = pkgs.writers.writeFishBin "waybar-recording" {
        makeWrapperArgs = ["--prefix" "PATH" ":" (pkgs.lib.makeBinPath [pkgs.procps])];
      } (builtins.readFile "${self}/scripts/waybar/recording.fish");
      gamepad = pkgs.writers.writeFishBin "waybar-gamepad" {
        makeWrapperArgs = ["--prefix" "PATH" ":" (pkgs.lib.makeBinPath [pkgs.coreutils pkgs.libnotify])];
      } (builtins.readFile "${self}/scripts/waybar/gamepad.fish");
      mouseScript = pkgs.writers.writeFishBin "waybar-mouse" {
        makeWrapperArgs = [
          "--prefix"
          "PATH"
          ":"
          (pkgs.lib.makeBinPath [
            pkgs.coreutils
            inputs.shark-nix.packages.${pkgs.stdenv.hostPlatform.system}.shark-battery
          ])
        ];
      } (builtins.readFile "${self}/scripts/waybar/mouse.fish");
      # waybar names its bar modules after the compositor (niri/*, hyprland/*)
      wm =
        if host.wm == "hyprland"
        then "hyprland"
        else "niri";
    in {
      # wrap waybar so the bar's own on-click/exec tools are declared deps,
      # not whatever happens to be on the session PATH
      imports = [
        (inputs.nwm.lib.getInstallModule {
          name = "waybar";
          value = {wlib, ...}: {
            imports = [wlib.modules.default];
            config.binName = "waybar";
          };
        })
      ];

      wrappers.waybar.enable = true;
      wrappers.waybar.package = pkgs.waybar;
      wrappers.waybar.runtimePkgs = with pkgs; [
        playerctl
        libnotify
        procps
        wireplumber
        brightnessctl
      ];

      home.packages = with pkgs; [playerctl] ++ [dndScript];
      stylix.targets.waybar.enable = true;
      stylix.targets.waybar.enableLeftBackColors = false;
      stylix.targets.waybar.background = lib.mkForce "alpha(@base00, 0.55)";

      programs.waybar = {
        enable = true;
        package = config.wrappers.waybar.wrapper;
        systemd.enable = true;
        style =
          /*
          css
          */
          ''
             #waybar {
               min-height: 32px;
             }

             .modules-left #workspaces button {
              border-radius: 0;
            }
            .modules-left #workspaces button.active,
            .modules-left #workspaces button.focused {
              color: @base0E;
              border-radius: 0;
              border-bottom-color: @base0E;
            }

            #upower, #battery  { border-bottom: 3px solid @base0B; }
            #custom-vpn {border-bottom: 3px solid @base0C;}
            #wireplumber, #pulseaudio, #sndio {
               border-bottom: 3px solid @base07;
            }
            #clock { border-bottom: 3px solid @base06; }
            #backlight {border-bottom: 3px solid @base05;}
            #bluetooth {border-bottom: 3px solid @base0D;}
            #custom-dnd {padding: 0 5px; min-width: 18px; border-bottom: 3px solid @base04;}
            #custom-gamepad {padding: 0 5px; border-bottom: 3px solid @base0E;}
            #custom-mouse-logitech, #custom-mouse-attackshark {padding: 0 5px; border-bottom: 3px solid @base0F;}
            #custom-recording {padding: 0 5px; min-width: 18px; border-bottom: 3px solid @base08;}
            #custom-recording.recording {color: @base08; border-bottom-color: @base08;}
            #tray {border-bottom: 3px solid @base0C;}
            #cpu { border-bottom: 3px solid @base09; }
            #memory { border-bottom: 3px solid @base0A; }
            #window { margin:0 5px; border-bottom: 3px solid @base03 }
            window#waybar.empty #window { border-bottom: none; margin: 0; padding: 0; }
            #mpris { margin:0 5px }

          '';
        settings.mainBar = {
          layer = "top";
          position = "top";
          height = 32;
          spacing = 5;

          modules-left = [
            "${wm}/workspaces"
            "${wm}/window"
            "group/mpris"
          ];
          modules-center = [
            "clock"
          ];
          modules-right = builtins.filter (m: m != null) [
            "tray"
            "privacy"
            "bluetooth"
            "custom/mouse-logitech"
            "custom/mouse-attackshark"
            "custom/gamepad"
            "custom/dnd"
            "custom/recording"
            (
              if host.isLaptop
              then "battery"
              else null
            )
            (
              if host.isLaptop
              then "backlight"
              else null
            )
            "cpu"
            "memory"
            "wireplumber"
          ];

          "${wm}/workspaces" =
            {
              on-click = "activate";
            }
            // (
              if wm == "hyprland"
              then {format = "{id}";}
              else {
                all-outputs = false;
                hide-empty = true;
                format = "{index}";
              }
            );

          "${wm}/window" = {
            max-length = 30;
            icon = true;
            icon-size = 16;
            format = "{title}";
          };

          "group/mpris".orientation = "inherit";
          "group/mpris".drawer.transition-duration = 300;
          "group/mpris".drawer.transition-left-to-right = true;
          "group/mpris".drawer.click-to-reveal = false;
          "group/mpris".modules = ["mpris#icon" "mpris#info"];

          "mpris#icon" = {
            format = "{status_icon}";
            format-paused = "{status_icon}";
            status-icons.playing = "󰝚 ";
            status-icons.paused = "󰏤";
            status-icons.stopped = "󰓛";
            on-click = "playerctl play-pause";
            tooltip = false;
          };

          "mpris#info" = {
            format = "{player_icon} {dynamic}";
            format-paused = "{player_icon} {dynamic}";
            dynamic-len = 25;
            dynamic-order = ["title" "artist"];
            tooltip = false;
          };

          cpu.format = "󰻠 {usage}%";
          cpu.tooltip-format = "CPU: {usage}% | {avg_frequency}GHz";
          cpu.interval = 3;

          memory.format = "󰍛 {percentage}%";
          memory.tooltip-format = "{used:0.1f}G / {total:0.1f}G";
          memory.interval = 3;

          wireplumber = {
            format = "{icon} {volume}%";
            format-muted = " Muted";
            format-icons = ["" "" ""];
            on-click = "wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle";
            on-scroll-up = "soundctl up";
            on-scroll-down = "soundctl down";
          };

          clock.format = "{:%m/%d %H:%M}";
          clock.on-click = "waycal";

          "custom/dnd" = {
            exec = "${dndScript}/bin/waybar-dnd";
            return-type = "json";
            signal = 10;
            on-click = "dnd-toggle";
          };

          "custom/gamepad" = {
            exec = "${gamepad}/bin/waybar-gamepad";
            return-type = "json";
            interval = 2;
            tooltip = true;
          };

          "custom/mouse-logitech" = {
            exec = "${mouseScript}/bin/waybar-mouse logitech";
            return-type = "json";
            interval = 60;
            tooltip = true;
          };

          "custom/mouse-attackshark" = {
            exec = "${mouseScript}/bin/waybar-mouse attackshark";
            return-type = "json";
            interval = 60;
            tooltip = true;
          };

          "custom/recording" = {
            exec = "${recordingScript}/bin/waybar-recording";
            return-type = "json";
            signal = 11;
            on-click = "record-toggle";
          };

          bluetooth = {
            format = "󰂯 {status}";
            format-no-controller = "";
            format-connected = "󰂱 {device_alias}";
            format-connected-battery = "󰂱 {device_alias} {device_battery_percentage}%";
            on-click = "${host.defaults.terminal} -e bluetui";
            tooltip-format = "{controller_alias}\t{controller_address}\n\n{num_connections} connected";
            tooltip-format-connected = "{controller_alias}\t{controller_address}\n\n{num_connections} connected\n\n{device_enumerate}";
            tooltip-format-enumerate-connected = "{device_alias}\t{device_address}";
          };

          battery = {
            states.warning = 40;
            states.critical = 15;
            format = "{icon} {capacity}%";
            tooltip-format = "{capacity}% ({timeTo})";
            format-icons.default = ["󰂎" "󰁺" "󰁻" "󰁼" "󰁽" "󰁾" "󰁿" "󰂀" "󰂁" "󰂂" "󰁹"];
            format-icons.charging = ["󰢟" "󰢜" "󰂆" "󰂇" "󰂈" "󰢝" "󰂉" "󰢞" "󰂊" "󰂋" "󰂅"];
            on-click = "fuzzel-battery";
          };

          backlight = {
            device = "intel_backlight";
            format = "{icon} {percent}%";
            format-icons = ["󰃝" "󰃞" "󰃟" "󰃠"];
            tooltip-format = "{percent}%";
            on-scroll-up = "brightnessctl set +5%";
            on-scroll-down = "brightnessctl set 5%-";
          };

          tray.spacing = 8;

          privacy = {
            icon-spacing = 4;
            icon-size = 14;
            transition-duration = 250;
            modules = [
              {
                type = "screenshare";
                tooltip = true;
              }
              {
                type = "audio-in";
                tooltip = true;
              }
            ];
          };
        };
      };
    };
  };
}
