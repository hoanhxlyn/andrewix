{
  inputs,
  self,
  ...
}: {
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
      ({modulesPath, ...}: {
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
        # The shared age key, mounted from the host so sops-nix decrypts at boot.
        virtualisation.sharedDirectories."sops-keys".source = "/home/andrew/.config/sops-nix";
        virtualisation.sharedDirectories."sops-keys".target = "/home/andrew/.config/sops-nix";
        virtualisation.graphics = false;
        virtualisation.memorySize = 2048;
        virtualisation.cores = 2;
        system.stateVersion = "26.05";
      })
    ];
  };
}
