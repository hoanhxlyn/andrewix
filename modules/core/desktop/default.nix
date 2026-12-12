{__findFile, ...}: {
  core.desktop = {host, ...}: {
    # GNOME brings its own login (GDM), bar, notifications, launcher, idle and
    # screenshot handling; Ly conflicts with GDM on `displayManager.job.execCmd`.
    includes =
      [
        <core.desktop.xserver>
      ]
      ++ (
        if host.wm == "gnome"
        then [<core.desktop.de.gnome>]
        else if host.wm == "kde"
        then [<core.desktop.de.kde>]
        else [
          <core.desktop.login>
          <core.desktop.misc>
          (
            if host.wm == "hyprland"
            then <core.desktop.wm.hyprland>
            else <core.desktop.wm.niri>
          )
        ]
      );
  };
}
