{
  __findFile,
  inputs,
  ...
}: {
  flake-file.inputs.noctalia-greeter = {
    url = "github:noctalia-dev/noctalia-greeter";
    inputs.nixpkgs.follows = "nixpkgs";
  };
  core.desktop.login.noctalia-greeter = {host, ...}: {
    nixos = {
      config,
      lib,
      ...
    }: {
      imports = [inputs.noctalia-greeter.nixosModules.default];
      services.displayManager.noctalia-greeter =
        lib.mkIf (host.login == "noctalia-greeter")
        {
          enable = true;
          passwordless-sync-users = ["andrew"];
          # follow whatever the shell synced (palette/wallpaper/font/radius);
          # falls back to the built-in scheme until the first sync runs
          settings.appearance.scheme = "Synced";
          settings.cursor.path = config.stylix.cursor.package;
          settings.cursor.theme = config.stylix.cursor.name;
          settings.cursor.size = config.stylix.cursor.size;
        };
    };
  };
}
