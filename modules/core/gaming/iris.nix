{__findFile, ...}: {
  core.gaming.iris = {
    nixos = {pkgs, ...}: {
      environment.systemPackages = [
        pkgs.appimage-run
        # The AppImage lives outside the store so the app can self-update.
        (pkgs.writeShellScriptBin "iris" ''
          # Closing the window (niri mod+q) leaves the process alive but
          # windowless; it holds the single-instance lock and silently
          # swallows every later launch. iris always starts fresh instead.
          pkill -f IrisLauncher 2>/dev/null
          sleep 0.3
          exec ${pkgs.appimage-run}/bin/appimage-run "$HOME/Applications/Iris/IrisLauncher.AppImage" "$@"
        '')
        (pkgs.makeDesktopItem {
          name = "iris-app";
          desktopName = "Iris App";
          exec = "iris %U";
          icon = "applications-games";
          categories = ["Game"];
        })
      ];
    };
  };
}
