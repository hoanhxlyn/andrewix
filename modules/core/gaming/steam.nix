{
  __findFile,
  inputs,
  ...
}: {
  # kernel-level ACE anti-cheat only passes under DW-Proton for Wuthering Waves
  flake-file.inputs.dw-proton = {
    # NOTE: pinned to 11.0-18; 11.0-19 tarball on dawn.wine stalls + resets mid-download
    url = "github:imaviso/dwproton-flake/c97bb2e470eabaf41b3f6bfa4174d00ce4a8917b";
    inputs.nixpkgs.follows = "nixpkgs";
  };

  core.gaming.steam = {
    includes = [
      (<den.batteries.unfree> [
        "steam"
        "steam-unwrapped"
      ])
    ];
    nixos = {pkgs, ...}: {
      hardware.graphics.enable32Bit = true;
      hardware.graphics.extraPackages = with pkgs; [
        vulkan-tools
      ];
      programs.steam = {
        enable = true;
        protontricks.enable = true;
        gamescopeSession.enable = true;
        extraCompatPackages = [inputs.dw-proton.packages.${pkgs.stdenv.hostPlatform.system}.dw-proton];
        remotePlay.openFirewall = true;
        dedicatedServer.openFirewall = true;
      };
      programs.gamemode.enable = true;
      programs.gamescope.enable = true;
      programs.gamescope.enableWsi = true;
    };
  };
}
