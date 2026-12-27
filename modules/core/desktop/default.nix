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
        else if host.wm == "noctalia"
        then [
          <core.desktop.login>
          <core.desktop.misc>
          <core.desktop.wm.niri>
          <core.desktop.de.noctalia>
        ]
        else if host.wm == "cosmic"
        then [
          <core.desktop.login>
          <core.desktop.misc>
          <core.desktop.de.cosmic>
          # niri stays selectable at the greeter as fallback session
          <core.desktop.wm.niri>
        ]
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
