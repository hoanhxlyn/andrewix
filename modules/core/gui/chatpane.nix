# NOTE: replaces caprine — Chatpane targets facebook.com/messages on the system
# webkit (Tauri), where the bankjaneo fork still ships a 100 MB Chromium AppImage.
# Bump `version` below, then `nix run .#write-flake && nix flake update chatpane`
# — the lock records the asset's hash itself, nothing to paste.
{inputs, ...}: let
  version = "3.3.1";
in {
  flake-file.inputs.chatpane = {
    url = "https://github.com/kristofferR/Chatpane/releases/download/v${version}/Chatpane_${version}_lin_x64.AppImage";
    flake = false;
  };
  core.gui.chatpane.homeManager = {pkgs, ...}: let
    # Autostart as a user service: niri processes no XDG autostart, and the
    # in-app "start at login" setting writes an entry nothing consumes.
    chatpane = pkgs.appimageTools.wrapType2 (finalAttrs: {
      pname = "chatpane";
      inherit version;
      src = inputs.chatpane;

      extraInstallCommands = ''
        install -m 444 -D ${finalAttrs.contents}/usr/share/applications/Chatpane.desktop \
          -t $out/share/applications
        cp -r ${finalAttrs.contents}/usr/share/icons $out/share
      '';
    });
  in {
    home.packages = [chatpane];

    systemd.user.services.chatpane-autostart.Unit.Description = "Chatpane";
    systemd.user.services.chatpane-autostart.Unit.After = ["graphical-session.target"];
    systemd.user.services.chatpane-autostart.Install.WantedBy = ["graphical-session.target"];
    systemd.user.services.chatpane-autostart.Service = {
      Type = "simple";
      ExecStart = "${chatpane}/bin/chatpane";
      Restart = "on-failure";
      RestartSec = "10s";
    };
  };
}
