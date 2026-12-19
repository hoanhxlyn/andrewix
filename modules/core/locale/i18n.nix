{
  inputs,
  self,
  ...
}: let
  version = "7.1.0";
  # NOTE: pkgs.fcitx5-lotus is 6.1.1 (Qt Widgets GUI); 7.x is the upstream QML
  # settings GUI — drop this vendored build once nixpkgs catches up. Bump
  # `version` below, then `nix run .#write-flake && nix flake update
  # fcitx5-lotus` — the lock records the source hash itself, nothing to paste.
  lotusPkg = import "${self}/modules/core/locale/_lotus.nix";
in {
  flake-file.inputs.fcitx5-lotus = {
    url = "github:LotusInputMethod/fcitx5-lotus/v${version}";
    flake = false;
  };
  core.locale.i18n = {
    nixos = {
      pkgs,
      lib,
      host,
      user,
      ...
    }: let
      lotus = pkgs.callPackage lotusPkg {
        src = inputs.fcitx5-lotus;
        inherit version;
      };
    in {
      i18n.defaultLocale = host.locale.lang;
      i18n.extraLocaleSettings = {
        LC_ADDRESS = host.locale.formats;
        LC_IDENTIFICATION = host.locale.formats;
        LC_MEASUREMENT = host.locale.formats;
        LC_MONETARY = host.locale.formats;
        LC_NAME = host.locale.formats;
        LC_NUMERIC = host.locale.formats;
        LC_PAPER = host.locale.formats;
        LC_TELEPHONE = host.locale.formats;
        LC_TIME = host.locale.time;
      };
      boot.kernelModules = lib.mkIf (!host.wsl.enable) ["uinput"];
      users.users.uinput_proxy = lib.mkIf (!host.wsl.enable) {
        isSystemUser = true;
        group = "input";
      };
      services.udev.packages = lib.mkIf (!host.wsl.enable) [lotus];
      systemd.packages = lib.mkIf (!host.wsl.enable) [lotus];
      systemd.targets.multi-user.wants = lib.mkIf (!host.wsl.enable) [
        "fcitx5-lotus-server@${user.userName}.service"
      ];
    };
    homeManager = {
      pkgs,
      host,
      ...
    }: let
      lotus = pkgs.callPackage lotusPkg {
        src = inputs.fcitx5-lotus;
        inherit version;
      };
    in {
      stylix.targets.fcitx5.colors.enable = false;
      i18n.inputMethod = {
        enable = true;
        type = "fcitx5";
        fcitx5.addons = with pkgs; [
          lotus
          fcitx5-gtk
          # kdePackages.fcitx5-qt
        ];
        fcitx5.waylandFrontend = true;
        fcitx5.settings = {
          addons.classicui.globalSection.UseDarkTheme = true;
          addons.lotus.globalSection = {
            AutoNonVnRestore = false;
            EnableMacro = false;
            Mode = "Uinput (Smooth)";
            W2U = "Non-Start";
            SpellCheck = false;
            UseLotusIcons = false;
            ShowModeSmooth = false;
            ShowModeSuperSmooth = false;
            ShowModeSurroundingText = false;
            ShowModeEmoji = false;
            ShowModeOff = false;
            # 7.x: Minecraft/Select modes are gone; Preedit/Default are new
            ShowModePreedit = false;
            ShowModeDefault = true;
          };
          # Empty KeyList section = hotkey disabled.
          addons.lotus.sections.ModeMenuKey = {};
          addons.lotus.sections.CycleModeKey = {};
          # fcitx5 stores KeyLists as numbered sub-sections, not flat keys.
          globalOptions."Hotkey/TriggerKeys"."0" = "Control+Shift_L";
          globalOptions."Hotkey/AltTriggerKeys" = {};
          globalOptions.Behavior.ShareInputState = "All";
          globalOptions.Behavior.ResetStateWhenFocusIn = false;
          globalOptions.Behavior.ShowInputMethodInformation = true;
          inputMethod.GroupOrder."0" = "Default";
          inputMethod."Groups/0".Name = "Default";
          inputMethod."Groups/0"."Default Layout" = host.input.keyboard.layout;
          inputMethod."Groups/0".DefaultIM = "keyboard-${host.input.keyboard.layout}";
          inputMethod."Groups/0/Items/0".Name = "keyboard-${host.input.keyboard.layout}";
          inputMethod."Groups/0/Items/1".Name = "lotus";
        };
      };
    };
  };
}
