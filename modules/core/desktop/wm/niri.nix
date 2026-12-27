{
  inputs,
  __findFile,
  ...
}: {
  flake-file.inputs.niri.url = "github:epireyn/niri-flake";

  core.desktop.wm.niri = {host, ...}: {
    # cosmic hosts keep niri only as a bare fallback session: its waybar/mako
    # systemd services and swayidle/swaylock would clash with cosmic's own.
    includes =
      if host.wm == "cosmic"
      then []
      else
        [
          <core.desktop.menu-launcher.fuzzel>
          <core.desktop.misc>
          <core.desktop.screenshot>
        ]
        ++ (
          if host.wm == "noctalia"
          then []
          else [<core.desktop.statusbar.waybar> <core.desktop.notification.mako>]
        );

    nixos = {pkgs, ...}: {
      nixpkgs.overlays = [inputs.niri.overlays.niri];
      nix.settings.substituters = ["https://niri-epireyn.cachix.org"];
      nix.settings.trusted-public-keys = ["niri-epireyn.cachix.org-1:tlVyFN7CtsDT+ZcLPS+ekFWeT1X6X4OqvWqbBMyIzFA="];
      environment.systemPackages = with pkgs; [
        acpilight
        wl-screenrec
        xwayland-satellite
        networkmanagerapplet
      ];
      programs.niri.enable = true;
      programs.niri.useNautilus = false;
      programs.niri.package = pkgs.niri-stable;
      security.polkit.enable = true;
      services.playerctld.enable = true;
    };

    homeManager = {
      lib,
      config,
      pkgs,
      ...
    }: let
      action = config.lib.niri.actions;
      # NOTE: Wuthering Waves; 3513350 is its Steam AppID, plain "steam" would
      # also hit the Steam client and every other game.
      fcitxExcludedApps = ["steam_app_3513350" "Client-Win64-Shipping.exe"];
      fcitxExcludedRegex = lib.concatStringsSep "|" (map lib.escapeRegex fcitxExcludedApps);
      # noctalia = cmd: ["noctalia" "msg"] ++ (lib.splitString " " cmd);
      noctalia = cmd: ["noctalia" "msg"] ++ (lib.splitString " " cmd);
      # noctalia native panels on the noctalia host, fuzzel menus on plain niri
      menu = {
        launcher =
          if host.wm == "noctalia"
          then noctalia "panel-toggle launcher"
          else ["fuzzel"];
        clipboard =
          if host.wm == "noctalia"
          then noctalia "panel-toggle clipboard"
          else ["fuzzel-clipboard"];
        hub =
          if host.wm == "noctalia"
          then noctalia "panel-toggle control-center"
          else ["fuzzel-hub"];
        audio =
          if host.wm == "noctalia"
          then noctalia "panel-toggle control-center audio"
          else ["fuzzel-audio"];
        power =
          if host.wm == "noctalia"
          then noctalia "panel-toggle session"
          else ["fuzzel-power"];
      };
      terminalName = host.defaults.terminal;
      browserBin =
        {
          zen = "zen-beta";
          helium = "helium";
          firefox = "firefox";
        }.${
          host.defaults.browser
        };
      # Generated binds (shrinks repetitive entries)
      arrowFocus = builtins.listToAttrs (map (dir: {
        name = "Mod+${dir}";
        value.hotkey-overlay.hidden = true;
        value.action =
          {
            Left = action.focus-column-left;
            Down = action.focus-window-or-workspace-down;
            Up = action.focus-window-or-workspace-up;
            Right = action.focus-column-right;
          }.${
            dir
          };
      }) ["Left" "Down" "Up" "Right"]);
      arrowMonitor = builtins.listToAttrs (map (dir: {
        name = "Mod+Shift+${dir}";
        value.hotkey-overlay.hidden = true;
        value.action =
          {
            Left = action.focus-monitor-left;
            Right = action.focus-monitor-right;
          }.${
            dir
          };
      }) ["Left" "Right"]);
      wsFocus = builtins.listToAttrs (map (n: {
        name = "Mod+${toString n}";
        value.hotkey-overlay.hidden = true;
        value.action.focus-workspace = n;
      }) [1 2 3 4 5]);
      wsMove = builtins.listToAttrs (map (n: {
        name = "Mod+Ctrl+${toString n}";
        value.hotkey-overlay.hidden = true;
        value.action.move-column-to-workspace = n;
      }) [1 2 3 4 5]);
      arrowMove = builtins.listToAttrs (map (dir: {
        name = "Mod+Ctrl+${dir}";
        value.hotkey-overlay.hidden = true;
        value.action =
          {
            Left = action.move-column-left;
            Down = action.move-window-down-or-to-workspace-down;
            Up = action.move-window-up-or-to-workspace-up;
            Right = action.move-column-right;
          }.${
            dir
          };
      }) ["Left" "Down" "Up" "Right"]);
    in {
      imports = [inputs.niri.homeModules.config inputs.niri.homeModules.stylix];
      nixpkgs.overlays = [inputs.niri.overlays.niri];
      programs.niri.package = pkgs.niri-stable;
      programs.niri.settings = {
        input = {
          keyboard.repeat-rate = host.input.keyboard.repeatRate;
          keyboard.repeat-delay = host.input.keyboard.repeatDelay;
          keyboard.track-layout = "global";
          touchpad = {
            inherit (host.input.touchpad) tap;
            natural-scroll = host.input.touchpad.naturalScroll;
            dwt = host.input.touchpad.disableWhileTyping;
          };
          mouse.accel-profile = host.input.mouse.accelProfile;
          focus-follows-mouse.max-scroll-amount = "0%";
          workspace-auto-back-and-forth = true;
        };

        cursor.hide-when-typing = host.accessibility.hideCursorWhenTyping;

        animations = {
          inherit (host.accessibility.animations) enable slowdown;
        };

        outputs = host.monitors or {};

        layout = {
          gaps = 10;
          center-focused-column = "always";
          default-column-width.proportion = 0.7;
          preset-column-widths = [
            {proportion = 0.7;}
            {proportion = 0.5;}
            {proportion = 0.3;}
          ];
          focus-ring.enable = false;
          focus-ring.width = 3;
          border.enable = true;
          border.width = 3;
        };
        prefer-no-csd = true;

        spawn-at-startup =
          lib.optional (host.wm != "noctalia") {command = ["${pkgs.swaybg}/bin/swaybg" "-i" config.stylix.image];}
          ++ lib.optional (host.wm == "noctalia") {command = ["noctalia"];};

        hotkey-overlay.skip-at-startup = true;
        hotkey-overlay.hide-not-bound = true;

        screenshot-path = "~/Pictures/Screenshots/Screenshot_%Y-%m-%d_%H-%M-%S.png";

        environment.QT_QPA_PLATFORM = "wayland;xcb";
        environment.GTK_USE_PORTAL = "1";

        switch-events = lib.mkIf (host.isLaptop or false) {
          lid-close.action.spawn = ["${pkgs.niri-stable}/bin/niri" "msg" "action" "power-off-monitors"];
        };

        binds = with action;
          lib.mkMerge [
            {
              # App launchers
              "Mod+T".hotkey-overlay.title = "Terminal";
              "Mod+T".action.spawn = [terminalName];
              # "Mod+E" = {
              #   hotkey-overlay.title = "Yazi Files";
              #   action.spawn = [terminalName "-e" "yazi"];
              # };
              "Mod+B".hotkey-overlay.title = "Browser";
              "Mod+B".action.spawn = [browserBin];
              "Mod+N".hotkey-overlay.title = "Network";
              "Mod+N".action.spawn = ["nm-connection-editor"];
              "Mod+Ctrl+B".hotkey-overlay.title = "Bluetooth";
              "Mod+Ctrl+B".action.spawn = [terminalName "-e" "bluetui"];
              # Window management
              "Mod+Q".hotkey-overlay.title = "Close window";
              "Mod+Q".action = close-window;
              "Mod+F".hotkey-overlay.title = "Maximize column";
              "Mod+F".action = maximize-column;
              "Mod+Shift+F".hotkey-overlay.title = "Toggle window fullscreen";
              "Mod+Shift+F".action = fullscreen-window;
              "Mod+W".hotkey-overlay.title = "Toggle column tabbed";
              "Mod+W".action = toggle-column-tabbed-display;
              "Mod+Slash".action = show-hotkey-overlay;
              "Mod+O".repeat = false;
              "Mod+O".hotkey-overlay.title = "Overview";
              "Mod+O".action = toggle-overview;
              "Mod+H".action = focus-column-left;
              "Mod+J".action = focus-window-or-workspace-down;
              "Mod+K".action = focus-window-or-workspace-up;
              "Mod+L".action = focus-column-right;
              "Mod+Comma".action = consume-or-expel-window-left;
              "Mod+Period".action = consume-or-expel-window-right;
              "Mod+R".action = switch-preset-column-width;
              "Mod+Shift+R".action = switch-preset-window-height;
              "Mod+Ctrl+R".action = reset-window-height;
              "Mod+Ctrl+F".action = expand-column-to-available-width;
              "Mod+Ctrl+C".action = center-visible-columns;
              "Mod+V".hotkey-overlay.title = "Toggle floating";
              "Mod+V".action = toggle-window-floating;
              "Mod+Ctrl+V".action = switch-focus-between-floating-and-tiling;

              # Move column (Ctrl + hjkl)
              "Mod+Shift+H".action = focus-monitor-left;
              "Mod+Shift+L".action = focus-monitor-right;
              "Shift+Alt+H".action = move-column-to-monitor-left;
              "Shift+Alt+L".action = move-column-to-monitor-right;
              "Shift+Alt+Left".action = move-column-to-monitor-left;
              "Shift+Alt+Right".action = move-column-to-monitor-right;
              "Mod+Ctrl+H".action = move-column-left;
              "Mod+Ctrl+J".action = move-window-down-or-to-workspace-down;
              "Mod+Ctrl+K".action = move-window-up-or-to-workspace-up;
              "Mod+Ctrl+L".action = move-column-right;

              # Column resize (hidden — fine tuning)
              "Mod+Minus".hotkey-overlay.hidden = true;
              "Mod+Minus".action.set-column-width = "-10%";
              "Mod+Equal".hotkey-overlay.hidden = true;
              "Mod+Equal".action.set-column-width = "+10%";
              "Mod+Shift+Minus".hotkey-overlay.hidden = true;
              "Mod+Shift+Minus".action.set-window-height = "-10%";
              "Mod+Shift+Equal".hotkey-overlay.hidden = true;
              "Mod+Shift+Equal".action.set-window-height = "+10%";

              # Screenshots & Recording
              # Audio
              "XF86AudioRaiseVolume".allow-when-locked = true;
              "XF86AudioRaiseVolume".action.spawn = ["soundctl" "up"];
              "XF86AudioLowerVolume".allow-when-locked = true;
              "XF86AudioLowerVolume".action.spawn = ["soundctl" "down"];
              "XF86AudioMute".allow-when-locked = true;
              "XF86AudioMute".action.spawn = ["wpctl" "set-mute" "@DEFAULT_AUDIO_SINK@" "toggle"];
              "XF86AudioMicMute".allow-when-locked = true;
              "XF86AudioMicMute".action.spawn = ["wpctl" "set-mute" "@DEFAULT_SOURCE@" "toggle"];
              "Mod+M".hotkey-overlay.title = "Mute";
              "Mod+M".allow-when-locked = true;
              "Mod+M".action.spawn = ["wpctl" "set-mute" "@DEFAULT_AUDIO_SINK@" "toggle"];
              "Mod+Page_Up".hotkey-overlay.title = "Volume up";
              "Mod+Page_Up".allow-when-locked = true;
              "Mod+Page_Up".action.spawn = ["soundctl" "up"];
              "Mod+Page_Down".hotkey-overlay.title = "Volume down";
              "Mod+Page_Down".allow-when-locked = true;
              "Mod+Page_Down".action.spawn = ["soundctl" "down"];

              # Media
              "XF86AudioPlay".allow-when-locked = true;
              "XF86AudioPlay".action.spawn = ["playerctl" "play-pause"];
              "XF86AudioStop".allow-when-locked = true;
              "XF86AudioStop".action.spawn = ["playerctl" "stop"];
              "XF86AudioPrev".allow-when-locked = true;
              "XF86AudioPrev".action.spawn = ["playerctl" "previous"];
              "XF86AudioNext".allow-when-locked = true;
              "XF86AudioNext".action.spawn = ["playerctl" "next"];

              # Brightness
              "XF86MonBrightnessUp".allow-when-locked = true;
              "XF86MonBrightnessUp".action.spawn = ["xbacklight" "-inc" "5"];
              "XF86MonBrightnessDown".allow-when-locked = true;
              "XF86MonBrightnessDown".action.spawn = ["xbacklight" "-dec" "5"];
              "Mod+Shift+Page_Up".hotkey-overlay.title = "Brightness up";
              "Mod+Shift+Page_Up".allow-when-locked = true;
              "Mod+Shift+Page_Up".action.spawn = ["brightnessctl" "set" "+5%"];
              "Mod+Shift+Page_Down".hotkey-overlay.title = "Brightness down";
              "Mod+Shift+Page_Down".allow-when-locked = true;
              "Mod+Shift+Page_Down".action.spawn = ["brightnessctl" "set" "5%-"];
            }
            arrowFocus
            arrowMonitor
            wsFocus
            wsMove
            arrowMove
            # menu/screenshot helpers only exist when the WM hosts its chrome
            (lib.mkIf (host.wm != "cosmic") {
              "Mod+Space".hotkey-overlay.title = "Launcher";
              "Mod+Space".action.spawn = menu.launcher;
              "Mod+C".hotkey-overlay.title = "Calendar";
              "Mod+C".action.spawn = ["waycal"];
              "Mod+Y".hotkey-overlay.title = "Clipboard";
              "Mod+Y".action.spawn = menu.clipboard;
              "Mod+Ctrl+Space".hotkey-overlay.title = "Hub";
              "Mod+Ctrl+Space".action.spawn = menu.hub;
              "Mod+A".hotkey-overlay.title = "Audio";
              "Mod+A".action.spawn = menu.audio;
              "Mod+E".hotkey-overlay.title = "Emoji";
              "Mod+E".action.spawn = ["fuzzel-emoji"];
              "Mod+X".hotkey-overlay.title = "Power";
              "Mod+X".action.spawn = menu.power;
              # repeat = false: one-shot commands, holding the key must not spam them
              "Mod+S".repeat = false;
              "Mod+S".hotkey-overlay.title = "Screenshot annotate";
              "Mod+S".action.spawn = ["screenshot-annotate"];
              "Mod+Shift+S".repeat = false;
              "Mod+Shift+S".hotkey-overlay.title = "Screenshot fullscreen";
              "Mod+Shift+S".action.spawn = ["screenshot-fullscreen"];
              "Mod+Ctrl+S".repeat = false;
              "Mod+Ctrl+S".hotkey-overlay.title = "Record screen";
              "Mod+Ctrl+S".action.spawn = ["record-toggle"];
            })
            (lib.mkIf ((host.isLaptop or false) && host.wm != "cosmic") {
              "Mod+G".hotkey-overlay.title = "Battery";
              "Mod+G".action.spawn = ["fuzzel-battery"];
            })
            (lib.mkIf (host.wm != "noctalia" && host.wm != "cosmic") {
              "Mod+Ctrl+D".hotkey-overlay.title = "Dismiss Notification";
              "Mod+Ctrl+D".action.spawn = ["makoctl" "dismiss"];
              "Mod+Ctrl+N".hotkey-overlay.title = "Toggle DND";
              "Mod+Ctrl+N".action.spawn = ["dnd-toggle"];
            })
            (lib.mkIf (host.wm == "noctalia") {
              "Mod+Ctrl+D".hotkey-overlay.title = "Dismiss Notification";
              "Mod+Ctrl+D".action.spawn = noctalia "notification-clear-active";
              "Mod+Ctrl+N".hotkey-overlay.title = "Toggle DND";
              "Mod+Ctrl+N".action.spawn = noctalia "notification-dnd-toggle";
            })
          ];
        layer-rules = [
          {
            matches = [
              {namespace = "^ironbar$";}
              {namespace = "^waybar$";}
            ];
            background-effect.blur = true;
          }
          # noctalia publishes its own blur; xray off samples windows behind
          # instead of the wallpaper so glass surfaces look right
          {
            matches = [
              {namespace = "^noctalia-(bar-.+|notification|dock|panel|attached-panel|osd)$";}
            ];
            background-effect.xray = false;
          }
        ];
        window-rules = [
          {
            matches = [
              {
                app-id = "firefox";
                title = "Picture-in-Picture";
              }
              {
                app-id = "zen*";
                title = "Picture-in-Picture";
              }
              {
                app-id = "helium";
                title = "Picture-in-Picture";
              }
            ];
            open-floating = true;
          }
          # Small modal dialogs: float centered so the tiling column doesn't resize them
          {
            matches = [
              {
                app-id = "^org\\.keepassxc\\.KeePassXC$";
                title = "KeePassXC - Passkey credentials";
              }
              {app-id = "^org\\.fcitx\\.$";}
              {app-id = "nm-connection-editor";}
            ];
            open-floating = true;
          }
          # Terminals
          {
            matches = [
              {app-id = "^Alacritty$";}
              {app-id = "^com\\.mitchellh\\.ghostty$";}
              {app-id = "kitty*";}
              {app-id = "rio*";}
              {app-id = "^org\\.wezfurlong\\.wezterm$";}
            ];
            background-effect.blur = true;
            draw-border-with-background = false;
          }
          # Applications
          {
            matches = [
              {app-id = "^cursor$";}
              {app-id = "^helium$";}
              {app-id = "^zen$";}
              {app-id = "^steam$";} # main window sizes itself, don't let niri shrink the column
              {app-id = "^(onlyoffice-desktopeditors|ONLYOFFICE)$";} # tile normally, don't self-maximize
            ];
            open-maximized = false;
            default-column-width.proportion = 1.0;
          }
          {
            matches = [{app-id = "^steam$";}];
            excludes = [{title = "^(Steam|Steam Big Picture Mode)$";}];
            open-floating = true;
          }
          {
            matches = [
              {
                app-id = "^steam$";
                title = "^Steam Settings$";
              }
            ];
            open-floating = true;
            default-column-width.proportion = 0.8;
            default-window-height.proportion = 0.8;
          }
          {
            matches = [{}];
            geometry-corner-radius = {
              top-left = 3.0;
              top-right = 3.0;
              bottom-left = 3.0;
              bottom-right = 3.0;
            };
            clip-to-geometry = true;
          }
        ];
      };

      # NOTE: fcitx5 core semantics: when active it uses the group default IM
      # (lotus — a default pointing at the first item is rewritten to the second
      # one at load), when inactive always the first item (plain keyboard). So
      # close while an excluded app is focused and, on leave, restore exactly
      # the pre-entry state: -o only if it was active before. Event-driven for
      # instant transitions (a late restore corrupts the first Telex word);
      # the 0.5s timeout re-closes stray trigger activations in-game.
      systemd.user.services.fcitx5-app-watch = lib.mkIf (fcitxExcludedApps != []) {
        Unit.Description = "Deactivate fcitx5 in excluded apps";
        Unit.After = ["fcitx5-daemon.service" "graphical-session.target"];
        Unit.PartOf = ["niri.service"];
        Install.WantedBy = ["graphical-session.target"];
        Service.ExecStart = pkgs.writeShellScript "fcitx5-app-watch" ''
          PATH=${lib.makeBinPath [pkgs.coreutils pkgs.niri-stable config.i18n.inputMethod.package pkgs.gnused]}
          excluded='${fcitxExcludedRegex}'
          prev_state=
          in_game=
          enforce() {
            local app state
            app=$(niri msg focused-window 2>/dev/null) || exit 1
            app=$(sed -n 's/^ *App ID: "\(.*\)"$/\1/p' <<<"$app")
            state=$(fcitx5-remote 2>/dev/null)
            if [[ $app =~ $excluded ]]; then
              [[ $in_game == 1 ]] || prev_state=$state
              in_game=1
              [[ $state == 1 ]] || fcitx5-remote -c 2>/dev/null
            elif [[ $in_game == 1 ]]; then
              in_game=
              [[ $prev_state == 2 ]] && fcitx5-remote -o 2>/dev/null
            fi
          }
          enforce
          while :; do
            read -r -t 0.5 line
            rc=$?
            if (( rc > 128 )); then
              enforce
            elif (( rc == 0 )); then
              case $line in "Window focus changed: "*) enforce ;; esac
            else
              exit 1
            fi
          done < <(niri msg event-stream)
        '';
        Service.Restart = "on-failure";
        Service.RestartSec = 2;
      };
    };
  };
}
