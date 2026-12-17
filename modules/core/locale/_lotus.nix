# Vendored fcitx5-lotus build — imported (not auto-discovered) by i18n.nix.
{
  lib,
  stdenv,
  acl,
  cmake,
  dbus,
  fcitx5,
  gettext,
  hicolor-icon-theme,
  kdePackages,
  libevdev,
  libinput,
  libnotify,
  libxcb,
  pkg-config,
  qt6,
  udev,
  wayland-scanner,
  src,
  version,
}:
stdenv.mkDerivation {
  pname = "fcitx5-lotus";
  inherit version src;

  nativeBuildInputs = [
    cmake
    gettext
    hicolor-icon-theme
    kdePackages.extra-cmake-modules
    pkg-config
    qt6.wrapQtAppsHook
    wayland-scanner
  ];

  buildInputs = [
    acl
    dbus
    fcitx5
    kdePackages.extra-cmake-modules
    libevdev
    libinput
    libnotify
    libxcb
    qt6.qtbase
    qt6.qtdeclarative
    qt6.qtsvg
    udev
  ];

  strictDeps = true;

  dontWrapQtApps = true;

  cmakeFlags = [
    "-DLOTUS_ALT_EXECUTABLE_PREFIX=/nix/store/"
    "-DLOTUS_SETFACL_EXECUTABLE=${acl}/bin/setfacl"
    "-DBUILD_TESTING=OFF"
  ];

  postFixup = ''
    wrapQtApp $out/bin/fcitx5-lotus-settings \
      --prefix XDG_DATA_DIRS : "${hicolor-icon-theme}/share"
  '';

  meta = with lib; {
    description = "Vietnamese input method engine for Fcitx5";
    homepage = "https://github.com/LotusInputMethod/fcitx5-lotus";
    license = licenses.gpl3Plus;
    platforms = platforms.linux;
  };
}
