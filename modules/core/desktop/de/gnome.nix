{
  core.desktop.de.gnome = {host, ...}: {
    # Mirror the swayidle mapping of core.desktop.misc.sway, which the other
    # WMs get: null powerManagement values mean never dim, lock or suspend.
    homeManager = {lib, ...}: let
      pm = host.powerManagement;
      uint32 = lib.hm.gvariant.mkUint32;
    in {
      dconf.settings = {
        "org/gnome/desktop/session".idle-delay =
          if pm.monitorOff == null
          then uint32 0
          else uint32 pm.monitorOff;
        "org/gnome/desktop/screensaver".lock-enabled = pm.lock != null;
        "org/gnome/settings-daemon/plugins/power" =
          {
            sleep-inactive-ac-type =
              if pm.suspend == null
              then "nothing"
              else "suspend";
            sleep-inactive-battery-type =
              if pm.suspend == null
              then "nothing"
              else "suspend";
          }
          // lib.optionalAttrs (pm.suspend != null) {
            sleep-inactive-ac-timeout = uint32 pm.suspend;
            sleep-inactive-battery-timeout = uint32 pm.suspend;
          };
        "org/gnome/desktop/peripherals/touchpad".natural-scroll = host.input.touchpad.naturalScroll;
        "org/gnome/desktop/peripherals/touchpad".tap-to-click = host.input.touchpad.tap;
        "org/gnome/desktop/peripherals/touchpad".two-finger-scrolling-enabled = true;
        "org/gnome/desktop/interface".color-scheme = "prefer-dark";
        "org/gnome/desktop/a11y/interface".show-status-shapes = false;
        "org/gnome/mutter".dynamic-workspaces = true;
        "org/gnome/mutter".experimental-features = ["scale-monitor-framebuffer" "kms-modifiers"];
        # Owns the key: keep every extension live on the box in this list.
        # NOTE: no kimpanel — it takes over fcitx5's UI and suspends classicui,
        # which owns the tray icon.
        "org/gnome/shell".enabled-extensions = [
          "appindicatorsupport@rgcjonas.gmail.com"
          "blur-my-shell@aunetx"
          "dash-to-panel@jderose9.github.com"
          "user-theme@gnome-shell-extensions.gcampax.github.com"
        ];
      };
      # stylix's qt target only supports "qtct", which provides no system tray
      # icon (ZapZap, KeePassXC); run the plain gtk3 platform theme instead.
      stylix.targets.qt.enable = false;
      qt.enable = true;
      qt.platformTheme.name = "gtk3";
      qt.style.name = "adwaita-dark";
    };
    nixos = {
      pkgs,
      lib,
      ...
    }: {
      services.desktopManager.gnome.enable = true;
      services.gnome.gnome-keyring.enable = lib.mkForce false;
      services.displayManager.gdm.enable = true;
      # NOTE: qgnomeplatform 0.8.4 (stylix's "gnome") ships no Qt6 tray icon;
      # qtbase's gtk3 theme does.
      environment.variables.QT_QPA_PLATFORMTHEME = lib.mkForce "gtk3";
      environment.gnome.excludePackages = with pkgs; [
        gnome-tour
        epiphany
        yelp
        rhythmbox
        gnome-contacts
        gnome-maps
        gnome-user-docs
        gnome-calculator
        simple-scan
      ];
      # NOTE: dash-to-panel 74 and blur-my-shell 78 support GNOME 51;
      # essential-tweaks (v8) only lists 49/50 and stays out until it does.
      environment.systemPackages = with pkgs; [
        gnomeExtensions.appindicator
        gnomeExtensions.blur-my-shell
        gnomeExtensions.dash-to-panel
        gnome-tweaks
      ];
    };
  };
}
