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
          "dash-to-panel@jderose9.github.com"
          "user-theme@gnome-shell-extensions.gcampax.github.com"
        ];
      };
      # NOTE: stylix's qt target writes this via the HM qt module; without the
      # override Qt apps load qgnomeplatform 0.8.4, which ships no Qt6 tray
      # icon (ZapZap, KeePassXC).
      home.sessionVariables.QT_QPA_PLATFORMTHEME = lib.mkForce "gtk3";
      systemd.user.sessionVariables.QT_QPA_PLATFORMTHEME = lib.mkForce "gtk3";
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
      environment.systemPackages = with pkgs; [
        # dash-to-panel 74 supports GNOME 51; blur-my-shell and essential-tweaks
        # stay out until upstream ships a 51 build.
        gnomeExtensions.appindicator
        gnomeExtensions.dash-to-panel
        gnome-tweaks
      ];
    };
  };
}
