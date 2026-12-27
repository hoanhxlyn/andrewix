{
  inputs,
  self,
  ...
}: {
  flake-file.inputs.noctalia = {
    url = "github:noctalia-dev/noctalia-shell";
    inputs.nixpkgs.follows = "nixpkgs";
  };
  # plugin registry as a flake = false checkout: path source keeps the offline
  # WARN check deterministic and updates ride nix flake update
  flake-file.inputs.community-plugins = {
    url = "github:noctalia-dev/community-plugins";
    flake = false;
  };
  flake-file.inputs.official-plugins = {
    url = "github:noctalia-dev/official-plugins";
    flake = false;
  };
  core.desktop.de.noctalia = {
    nixos = {
      config,
      lib,
      pkgs,
      ...
    }: {
      nix.settings.extra-substituters = ["https://noctalia.cachix.org"];
      nix.settings.extra-trusted-public-keys = ["noctalia.cachix.org-1:pCOR47nnMEo5thcxNDtzWpOxNFQsBRglJzxWPp3dkU4="];

      # NOTE: checkConfig exits 1 only on errors; unknown keys just WARN and no-op,
      # so the system build fails on any warning from the generated config too.
      system.checks = let
        hm = config.home-manager.users.andrew;
      in [
        (pkgs.runCommand "noctalia-config-warn-check" {} ''
          set -o pipefail
          ${lib.getExe hm.programs.noctalia.package} config validate ${hm.xdg.configFile."noctalia/config.toml".source} 2>&1 | tee log
          if grep -q '^WARN' log; then
            echo "noctalia config.toml has unknown-key warnings:" >&2
            cat log >&2
            exit 1
          fi
          touch $out
        '')
      ];
    };

    homeManager = {
      host,
      pkgs,
      ...
    }: let
      # scripts/waybar/{mouse,gamepad}.sh are bar-agnostic but the noctalia host
      # excludes <core.desktop.statusbar.waybar>, so wrap them here too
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
      gamepad = pkgs.writers.writeFishBin "waybar-gamepad" {
        makeWrapperArgs = ["--prefix" "PATH" ":" (pkgs.lib.makeBinPath [pkgs.coreutils pkgs.libnotify])];
      } (builtins.readFile "${self}/scripts/waybar/gamepad.fish");
      # agent-glow spawns python3 from the shell env; route it through uv so
      # the machine itself stays python-less
      python3Uv = pkgs.writeShellScriptBin "python3" ''
        exec ${pkgs.uv}/bin/uv run --no-project python "$@"
      '';
    in {
      imports = [inputs.noctalia.homeModules.default];
      programs.noctalia.enable = true;
      # plugin commands on noctalia's PATH: screen_recorder (gpu-screen-recorder,
      # slurp) and stdout (the shared bar scripts)
      # let bindings shadow `with`, so python3Uv resolves to the shim, not pkgs
      programs.noctalia.extraPackages = with pkgs; [gpu-screen-recorder slurp mouseScript gamepad python3Uv];
      # NOTE: noctalia snake_case schema; keys equal to its defaults are omitted,
      # stylix's noctalia target covers theme, font, wallpaper and panel opacities
      # (no bar geometry), so thickness/scale/padding/margins live here.
      programs.noctalia.settings = {
        shell = {
          telemetry_enabled = false;
          polkit_agent = true;
          avatar_path = "~/Pictures/Camera/avatar.jpg";
          screen_corners.enabled = true;
          corner_radius_scale = 1.5;
          panel.transparency_mode = "glass";
          greeter_sync.auto_sync = true;
          panel.open_near_click_control_center = true;
          # replaces the default action list wholesale, so all five are re-declared
          session.actions = [
            {
              action = "lock";
              countdown_seconds = 10;
              shortcut = "1";
            }
            {
              action = "logout";
              countdown_seconds = 10;
              shortcut = "2";
            }
            {
              action = "lock_and_suspend";
              countdown_seconds = 10;
              shortcut = "3";
            }
            {
              action = "reboot";
              countdown_seconds = 10;
              shortcut = "4";
            }
            {
              action = "shutdown";
              countdown_seconds = 10;
              shortcut = "5";
              variant = "destructive";
            }
          ];
        };
        bar.main = {
          # glass look: full-width edge-attached bar, translucent, flat top /
          # rounded bottom (concave_edge_corners default applies at margin_edge 0)
          margin_edge = 0;
          margin_ends = 0;
          padding = 2;
          # default 34; waybar was 32
          thickness = 40;
          scale = 1.2;
          # glass: translucent bar + blurred windows behind (niri xray rule)
          background_opacity = 0.6;
          shadow = false;
          radius_top_left = 0;
          radius_top_right = 0;
          radius_bottom_left = 14;
          radius_bottom_right = 14;
          capsule = true;
          capsule_fill = "surface_container";
          capsule_opacity = 0.6;
          capsule_radius = 4.0;
          start = ["workspaces" "active_window" "media"];
          center = ["clock"];
          # waybar module order; battery/brightness laptop-only
          end =
            [
              "tray"
              "privacy"
              "bluetooth"
              "mouse-logitech"
              "mouse-attackshark"
              "gamepad"
              "recorder"
            ]
            ++ (
              if host.isLaptop
              then ["battery" "brightness"]
              else []
            )
            ++ ["group:cpu-ram" "volume" "control-center"];
          # cpu and ram share one capsule instead of two pills
          capsule_group = [
            {
              id = "cpu-ram";
              members = ["cpu" "ram"];
            }
          ];
        };
        widget.workspaces.show_labels = true;
        widget.media.hide_when_no_media = true;
        widget.clock.format = "{:%d/%m %H:%M}";
        # label shows on hover, not always
        widget.battery.peek = true;
        battery.warning_threshold = 30;
        widget.privacy.hide_inactive = true;
        # waybar showed plain values, not gauges
        widget.cpu.type = "sysmon";
        widget.cpu.visualization = "none";
        widget.ram.type = "sysmon";
        widget.ram.stat = "ram_pct";
        widget.ram.visualization = "none";
        widget.recorder.type = "noctalia/screen_recorder:recorder";
        widget.mouse-logitech = {
          type = "tordex/stdout:bar";
          cmd = "waybar-mouse logitech noctalia";
          json = true;
          interval = 1;
        };
        widget.mouse-attackshark = {
          type = "tordex/stdout:bar";
          cmd = "waybar-mouse attackshark noctalia";
          json = true;
          interval = 1;
        };
        widget.gamepad = {
          type = "tordex/stdout:bar";
          cmd = "waybar-gamepad noctalia";
          json = true;
          interval = 2;
          interval_units = "1";
        };
        control_center.shortcuts = [
          # the dashboard renders at most 6
          {type = "wifi";}
          {type = "bluetooth";}
          {type = "wallpaper";}
          {type = "power_profile";}
          {type = "caffeine";}
          {type = "nightlight";}
        ];
        location.auto_locate = true;
        weather.enabled = true;
        bluetooth.connect_when_enabled = true;
        osd.hide_delay_ms = 2000;
        backdrop.enabled = true;
        lockscreen.blur_intensity = 0.75;
        plugins.auto_update = "none";
        # NOTE: registry checkout is a flake = false input; path source keeps the
        # build-time WARN check offline and updates ride nix flake update
        plugins.enabled = [
          "noctalia/screen_recorder"
          "tordex/stdout"
        ];
        plugins.source = [
          {
            name = "official";
            kind = "path";
            location = "${inputs.official-plugins}";
          }
          {
            name = "community";
            kind = "path";
            location = "${inputs.community-plugins}";
          }
        ];
        plugin_settings."noctalia/screen_recorder".directory = "~/Videos";
        plugin_settings."noctalia/screen_recorder".hide_inactive = true;
        idle.behavior.lock.enabled = true;
        idle.behavior.lock.timeout = 660;
        idle.behavior.screen-off.enabled = true;
        idle.behavior.screen-off.timeout = 600;
        idle.behavior.lock-and-suspend.enabled = true;
        idle.behavior.lock-and-suspend.timeout = 1800;
      };
    };
  };
}
