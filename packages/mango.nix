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
}: let
  cursorDefaultsConf = pkgs.writeText "mango-cursor-defaults.conf" ''
    cursor_theme=${gtk.passthru.theme.cursor}
    cursor_size=${toString gtk.passthru.theme.cursorSize}
    source_optional=~/.local/state/mango/cursor.conf
  '';

  screenshotRegion = pkgs.writeShellApplication {
    name = "screenshot-region";
    runtimeInputs = [
      pkgs.bash
      pkgs.coreutils
      pkgs.grim
      pkgs.satty
      pkgs.slurp
      pkgs.wayfreeze
    ];
    text = ''
      tmp=$(mktemp --suffix=.png)
      cleanup() {
        rm -f -- "$tmp"
      }
      trap cleanup EXIT
      trap 'exit 130' INT
      trap 'exit 143' TERM

      # shellcheck disable=SC2016
      SCREENSHOT_TMP="$tmp" wayfreeze --hide-cursor --after-freeze-cmd \
        'g=$(slurp) && [ -n "$g" ] && grim -g "$g" "$SCREENSHOT_TMP"; kill $PPID' || true

      if [[ -s "$tmp" ]]; then
        satty -f "$tmp"
      fi
    '';
  };
in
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
    suffixVar = [
      [
        "XCURSOR_PATH"
        ":"
        "~/.local/share/icons:~/.icons:${gtk.passthru.cursorBundle}/share/icons"
      ]
    ];
    sourcedFiles = pkgs.lib.mkBefore [
      ../mango/base.conf
      ../mango/binds.conf
      ../mango/rules.conf
      cursorDefaultsConf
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
        screenshotRegion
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
