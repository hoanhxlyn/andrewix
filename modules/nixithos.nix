{
  inputs,
  self,
  ...
}: let
  settings = import "${self}/modules/_settings.nix";
  # Hand-bound host context for aspect classes outside den (the mkHost
  # withSettings shape; wm/isLaptop pinned for the test VM).
  hostCtx =
    (builtins.removeAttrs settings ["profiles" "windows"])
    // {
      users = settings.profiles;
      inherit (settings) login;
      wm = "niri";
      isLaptop = false;
    };
in {
  flake-file.inputs.nixithos.url = "github:YoungEscapist/nixithos";

  # Outside den (pattern iso.nix). nixithos.nixosModules.default needs a nixpkgs
  # whose nixos module list matches its pin; if it ever drifts, this eval fails
  # first and issue #106 closes (no pinned-nixpkgs fallback).
  flake.nixosConfigurations.nixithos-test = inputs.nixpkgs.lib.nixosSystem {
    specialArgs = {inherit inputs self;};
    modules = [
      inputs.nixithos.nixosModules.default
      inputs.home-manager.nixosModules.home-manager
      # Phase 2 (issue #106): aspects pulled in by file (iso.nix pattern), one
      # group per build+boot test. Their `nixos` class modules are plain
      # modules, so den context args (host/user) are bound by hand here.
      ((import "${self}/modules/core/system/nix-setting.nix").core.nix-setting {
        host.isLaptop = false;
      }).nixos
      ((import "${self}/modules/core/services/sync/sops.nix" {inherit inputs self;})
        .core.services.sync.sops.nixos {user.userName = "andrew";})
      (import "${self}/modules/core/hardware/sound.nix" {inherit self;})
        .core.hardware.sound.nixos
      ((import "${self}/modules/core/desktop/wm/niri.nix" {
        inherit inputs;
        __findFile = _: throw "aspect brackets not resolved outside den";
      }).core.desktop.wm.niri {host = hostCtx;}).nixos
      ({
        modulesPath,
        lib,
        ...
      }: {
        imports = [
          (modulesPath + "/profiles/minimal.nix")
          (modulesPath + "/virtualisation/qemu-vm.nix")
        ];
        nixithos.init = "dinit";
        networking.hostName = "nixithos-test";
        nixpkgs.hostPlatform = "x86_64-linux";
        users.users.andrew.initialPassword = "admin123";
        users.users.andrew.isNormalUser = true;
        users.users.root.initialPassword = "admin123";
        # The shared age key, mounted OUTSIDE /home (stage 1 creates the
        # mountpoint as root, which would leave a root-owned ~/.config behind).
        virtualisation.sharedDirectories."sops-keys".source = "/home/andrew/.config/sops-nix";
        virtualisation.sharedDirectories."sops-keys".target = "/var/lib/sops-keys";
        # The aspects hardcode ~/.config/sops-nix/keys.txt; point both at the
        # mount instead.
        sops.age.keyFile = lib.mkForce "/var/lib/sops-keys/keys.txt";
        virtualisation.graphics = false;
        # Ephemeral disk like nixithos' own test VM — stale root-owned dirs
        # (from an old mountpoint) would otherwise survive between runs.
        virtualisation.diskImage = null;
        virtualisation.memorySize = 2048;
        virtualisation.cores = 2;
        system.stateVersion = "26.05";
        # HM user classes (issue #106 phase 2): same aspects as the nixos side;
        # extraSpecialArgs feeds their `inputs`/`self` args.
        home-manager.useUserPackages = true;
        home-manager.extraSpecialArgs = {inherit inputs self;};
        home-manager.users.andrew.imports = [
          ({lib, ...}: {
            home.username = "andrew";
            home.homeDirectory = "/home/andrew";
            sops.age.keyFile = lib.mkForce "/var/lib/sops-keys/keys.txt";
            # niri's spawn-at-startup embeds config.stylix.image (swaybg arg);
            # stylix stays default-off in the VM, so give it a real path.
            stylix.image = "${self}/config/background/background.png";
          })
          # niri.homeModules.stylix expects the stylix module in scope (every
          # real host has it); default-off here so it stays a no-op.
          inputs.stylix.homeModules.stylix
          ((import "${self}/modules/core/system/nix-setting.nix").core.nix-setting {
            host.isLaptop = false;
          }).homeManager
          (import "${self}/modules/core/services/sync/sops.nix" {inherit inputs self;})
            .core.services.sync.sops.homeManager
          (import "${self}/modules/core/hardware/sound.nix" {inherit self;})
            .core.hardware.sound.homeManager
          ((import "${self}/modules/core/desktop/wm/niri.nix" {
            inherit inputs;
            __findFile = _: throw "aspect brackets not resolved outside den";
          }).core.desktop.wm.niri {host = hostCtx;}).homeManager
        ];
      })
    ];
  };
}
