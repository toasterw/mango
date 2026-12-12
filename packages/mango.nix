{
  pkgs,
  wrappers,
  rofi,
  swaync,
  hyprlock,
  swayidle,
  swayosd,
  quickshell,
  awww,
  gtk,
}:
wrappers.wrappers.mangowc.wrap {
  inherit pkgs;
  env = {
    XDG_CURRENT_DESKTOP = "mango";
    XDG_SESSION_TYPE = "wayland";
    QT_QPA_PLATFORM = "wayland;xcb";
    QT_WAYLAND_DISABLE_WINDOWDECORATION = "1";
    GDK_BACKEND = "wayland,x11,*";
    XCURSOR_THEME = gtk.passthru.theme.cursor;
    XCURSOR_SIZE = toString gtk.passthru.theme.cursorSize;
    NIXOS_OZONE_WL = "1";
  };
  prefixVar = [
    [
      "XDG_DATA_DIRS"
      ":"
      "${gtk}/share"
    ]
  ];
  sourcedFiles = pkgs.lib.mkBefore [
    ../mango/base.conf
    ../mango/binds.conf
    ../mango/rules.conf
  ];
  runtimePkgs =
    map
    (data: {
      inherit data;
      prefix = true;
    })
    [
      awww
      gtk
      hyprlock
      quickshell
      rofi
      swayidle
      swaync
      swayosd
    ]
    ++ [
      pkgs.cliphist
      pkgs.coreutils
      pkgs.dbus
      pkgs.grim
      pkgs.kitty
      pkgs.mangowc
      pkgs.satty
      pkgs.slurp
      pkgs.wayfreeze
      pkgs.wl-clip-persist
      pkgs.wl-clipboard
      pkgs.wlr-randr
    ];
}
