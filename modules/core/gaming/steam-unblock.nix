{__findFile, ...}: {
  core.gaming.steam-unblock = {
    nixos = {
      services.zapret.enable = true;
      services.zapret.whitelist = [
        "steampowered.com"
        "steamcommunity.com"
        "steamcontent.com"
        "steamstatic.com"
        "steamserver.net"
        "steamusercontent.com"
        "steam-chat.com"
        "steamgames.com"
        "s.team"
      ];
      # NOTE: params are ISP-dependent; if Steam stays blocked, run blockcheck (needs root) to pick values.
      services.zapret.params = [
        "--filter-tcp=443"
        "--dpi-desync=fake,disorder2"
        "--dpi-desync-ttl=1"
        "--dpi-desync-autottl=2"
      ];
    };
  };
}
