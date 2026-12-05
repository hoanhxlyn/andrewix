{
  core.gui.zapzap.homeManager = {pkgs, ...}: {
    # NOTE: WhatsApp uploads camera frames via WebGL, which renders black on
    # NVIDIA WebEngine (rafatosta/zapzap#894) — drop WebGL, keep compositing.
    home.packages = [
      (pkgs.zapzap.overrideAttrs (old: {
        preFixup =
          old.preFixup
          + ''
            makeWrapperArgs+=(--set-default QTWEBENGINE_CHROMIUM_FLAGS "--disable-webgl")
          '';
      }))
    ];
  };
}
