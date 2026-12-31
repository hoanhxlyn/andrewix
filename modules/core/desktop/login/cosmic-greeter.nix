{
  core.desktop.login.cosmic-greeter = {host, ...}: {
    nixos = {lib, ...}:
      lib.mkIf (host.login == "cosmic-greeter") {
        services.displayManager.cosmic-greeter.enable = true;
      };
  };
}
