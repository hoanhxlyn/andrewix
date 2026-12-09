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
      };
    };
    nixos = {
      pkgs,
      lib,
      ...
    }: {
      services.desktopManager.gnome.enable = true;
      services.gnome.gnome-keyring.enable = lib.mkForce false;
      services.displayManager.gdm.enable = true;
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
        gnome-contacts
      ];
      environment.systemPackages = with pkgs; [
        # dash-to-panel 74 and kimpanel 94 support GNOME 51; blur-my-shell and
        # essential-tweaks stay out until upstream ships a 51 build.
        gnomeExtensions.dash-to-panel
        gnomeExtensions.kimpanel
        gnome-tweaks
      ];
    };
  };
}
