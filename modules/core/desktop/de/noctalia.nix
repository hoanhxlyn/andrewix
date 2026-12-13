{inputs, ...}: {
  flake-file.inputs.noctalia = {
    url = "github:noctalia-dev/noctalia-shell";
    inputs.nixpkgs.follows = "nixpkgs";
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
      imports = [inputs.noctalia.homeModules.default];
      programs.noctalia.enable = true;
      # NOTE: noctalia 5.7.0 snake_case schema; keys equal to its defaults are omitted,
      # stylix's noctalia target covers theme, font, wallpaper and panel opacities
      # (no bar geometry), so thickness/scale/padding/margins live here.
      programs.noctalia.settings = {
        shell = {
          telemetry_enabled = false;
          polkit_agent = true;
          avatar_path = "~/Pictures/Camera/avatar.jpg";
          screen_corners.enabled = true;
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
          margin_edge = 4;
          margin_ends = 4;
          padding = 2;
          # default 34; waybar was 32
          thickness = 40;
          scale = 1.2;
          capsule = true;
          capsule_fill = "surface_container";
          start = ["workspaces" "media"];
          center = ["clock"];
          end = ["tray" "network" "battery" "volume" "bluetooth" "brightness" "control-center"];
        };
        widget.workspaces.show_labels = true;
        widget.media.hide_when_no_media = true;
        widget.clock.format = "{:%d/%m %H:%M}";
        # label shows on hover, not always
        widget.battery.peek = true;
        battery.warning_threshold = 30;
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
        plugins.auto_update = "none";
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
