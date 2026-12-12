{
  core.desktop.de.kde = {
    homeManager.stylix.targets.kde.enable = true;
    nixos = {
      services.desktopManager.plasma6.enable = true;
      services.displayManager.sddm.enable = true;
    };
  };
}
