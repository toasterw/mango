{
  pkgs,
}:
let
  theme = {
    gtk = "rose-pine";
    icon = "rose-pine";
    cursor = "BreezeX-RosePine-Linux";
    cursorSize = 24;
    font = "Noto Sans 10";
  };

  rosePineGtkTheme = pkgs.stdenvNoCC.mkDerivation {
    pname = "rose-pine-gtk-theme";
    version = pkgs.rose-pine-icon-theme.version;
    src = pkgs.rose-pine-icon-theme.src;

    dontBuild = true;

    installPhase = ''
      runHook preInstall

      mkdir -p "$out/share/themes/${theme.gtk}"

      gtk3_dir=$(find . -maxdepth 3 -type d \( -name 'rose-pine-gtk' -o -name 'rose-pine' \) -exec test -d '{}/gtk-3.0' \; -print -quit)
      if [ -z "$gtk3_dir" ]; then
        echo "ERROR: could not locate rose-pine GTK3 theme directory in source:" >&2
        find . -maxdepth 3 >&2
        exit 1
      fi
      # Copy only GTK 3 theme files (skipping legacy GTK 2, GTK 4, and unrelated DE themes
      # such as cinnamon/metacity/openbox/unity/xfwm4).
      for entry in gtk-3.0 gtk-3.20 assets index.theme; do
        if [ -e "$gtk3_dir/$entry" ]; then
          cp -r "$gtk3_dir/$entry" "$out/share/themes/${theme.gtk}/"
        fi
      done

      mkdir -p "$out/share/rose-pine-gtk4"
      gtk4_css=$(find . -maxdepth 4 -type f \( -path '*/gtk4/*rose-pine.css' -o -path '*/gtk4/*rose-pine-gtk.css' -o -path '*/rose-pine*/gtk-4.0/gtk.css' \) ! -name '*moon*' ! -name '*dawn*' -print -quit)
      if [ -z "$gtk4_css" ]; then
        echo "ERROR: could not locate rose-pine GTK4 CSS in source:" >&2
        find . -maxdepth 4 >&2
        exit 1
      fi
      cp "$gtk4_css" "$out/share/rose-pine-gtk4/gtk.css"
      gtk4_dir=$(dirname "$gtk4_css")
      if [ -d "$gtk4_dir/assets" ]; then
        cp -r "$gtk4_dir/assets" "$out/share/rose-pine-gtk4/"
      fi

      # Complement upstream 2022 rose-pine/gtk4 CSS with Libadwaita 1.4+ sidebar/dialog/CSS-var tokens
      cat >> "$out/share/rose-pine-gtk4/gtk.css" <<'EOF'

@define-color sidebar_bg_color #1f1d2e;
@define-color sidebar_fg_color #e0def4;
@define-color sidebar_backdrop_color #191724;
@define-color sidebar_shade_color rgba(0, 0, 0, 0.25);

@define-color secondary_sidebar_bg_color #1f1d2e;
@define-color secondary_sidebar_fg_color #e0def4;
@define-color secondary_sidebar_backdrop_color #191724;
@define-color secondary_sidebar_shade_color rgba(0, 0, 0, 0.25);

@define-color dialog_bg_color #1f1d2e;
@define-color dialog_fg_color #e0def4;

@define-color thumbnail_bg_color #1f1d2e;
@define-color thumbnail_fg_color #e0def4;

:root {
  --accent-bg-color: #c4a7e7;
  --accent-fg-color: #191724;
  --accent-color: #c4a7e7;
  --destructive-bg-color: #eb6f92;
  --destructive-fg-color: #191724;
  --destructive-color: #eb6f92;
  --success-bg-color: #9ccfd8;
  --success-fg-color: #191724;
  --success-color: #9ccfd8;
  --warning-bg-color: #f6c177;
  --warning-fg-color: #191724;
  --warning-color: #f6c177;
  --error-bg-color: #eb6f92;
  --error-fg-color: #191724;
  --error-color: #eb6f92;
  --window-bg-color: #191724;
  --window-fg-color: #e0def4;
  --view-bg-color: #191724;
  --view-fg-color: #e0def4;
  --headerbar-bg-color: #191724;
  --headerbar-fg-color: #e0def4;
  --headerbar-backdrop-color: #191724;
  --sidebar-bg-color: #1f1d2e;
  --sidebar-fg-color: #e0def4;
  --sidebar-backdrop-color: #191724;
  --secondary-sidebar-bg-color: #1f1d2e;
  --secondary-sidebar-fg-color: #e0def4;
  --secondary-sidebar-backdrop-color: #191724;
  --card-bg-color: #1f1d2e;
  --card-fg-color: #e0def4;
  --dialog-bg-color: #1f1d2e;
  --dialog-fg-color: #e0def4;
  --popover-bg-color: #26233a;
  --popover-fg-color: #e0def4;
  --thumbnail-bg-color: #1f1d2e;
  --thumbnail-fg-color: #e0def4;
}
EOF

      if [ -f "$out/share/themes/${theme.gtk}/index.theme" ]; then
        sed -i 's/^GtkTheme=.*/GtkTheme=${theme.gtk}/' "$out/share/themes/${theme.gtk}/index.theme"
      fi

      runHook postInstall
    '';
  };

  settingsIniGtk3 = pkgs.writeText "gtk3-settings.ini" ''
    [Settings]
    gtk-theme-name=${theme.gtk}
    gtk-icon-theme-name=${theme.icon}
    gtk-cursor-theme-name=${theme.cursor}
    gtk-cursor-theme-size=${toString theme.cursorSize}
    gtk-font-name=${theme.font}
    gtk-application-prefer-dark-theme=1
  '';

  # Omit gtk-theme-name for GTK 4 so Libadwaita keeps its built-in widget stylesheet
  # and layers ~/.config/gtk-4.0/gtk.css color overrides cleanly on top.
  settingsIniGtk4 = pkgs.writeText "gtk4-settings.ini" ''
    [Settings]
    gtk-icon-theme-name=${theme.icon}
    gtk-cursor-theme-name=${theme.cursor}
    gtk-cursor-theme-size=${toString theme.cursorSize}
    gtk-font-name=${theme.font}
    gtk-application-prefer-dark-theme=1
  '';

  gtkThemeApply = pkgs.writeShellApplication {
    name = "gtk-theme-apply";
    runtimeInputs = [
      pkgs.coreutils
      pkgs.glib
    ];
    text = ''
      config_home="''${XDG_CONFIG_HOME:-''${HOME}/.config}"
      mkdir -p "''${config_home}/gtk-3.0" "''${config_home}/gtk-4.0"

      ln -sfn "${settingsIniGtk3}" "''${config_home}/gtk-3.0/settings.ini"
      ln -sfn "${settingsIniGtk4}" "''${config_home}/gtk-4.0/settings.ini"

      if [[ -f "${rosePineGtkTheme}/share/rose-pine-gtk4/gtk.css" ]]; then
        ln -sfn "${rosePineGtkTheme}/share/rose-pine-gtk4/gtk.css" "''${config_home}/gtk-4.0/gtk.css"
      fi
      if [[ -d "${rosePineGtkTheme}/share/rose-pine-gtk4/assets" ]]; then
        if [[ -d "''${config_home}/gtk-4.0/assets" && ! -L "''${config_home}/gtk-4.0/assets" ]]; then
          rm -rf "''${config_home}/gtk-4.0/assets"
        fi
        ln -sfn "${rosePineGtkTheme}/share/rose-pine-gtk4/assets" "''${config_home}/gtk-4.0/assets"
      fi

      export XDG_DATA_DIRS="${pkgs.gsettings-desktop-schemas}/share/gsettings-schemas/${pkgs.gsettings-desktop-schemas.name}''${XDG_DATA_DIRS:+:''${XDG_DATA_DIRS}}"
      export GIO_EXTRA_MODULES="${pkgs.dconf.lib}/lib/gio/modules''${GIO_EXTRA_MODULES:+:''${GIO_EXTRA_MODULES}}"

      gsettings set org.gnome.desktop.interface gtk-theme '${theme.gtk}' 2>/dev/null || true
      gsettings set org.gnome.desktop.interface icon-theme '${theme.icon}' 2>/dev/null || true
      gsettings set org.gnome.desktop.interface cursor-theme '${theme.cursor}' 2>/dev/null || true
      gsettings set org.gnome.desktop.interface cursor-size ${toString theme.cursorSize} 2>/dev/null || true
      gsettings set org.gnome.desktop.interface font-name '${theme.font}' 2>/dev/null || true
      gsettings set org.gnome.desktop.interface color-scheme 'prefer-dark' 2>/dev/null || true
    '';
  };
in
pkgs.symlinkJoin {
  name = "rose-pine-gtk-bundle";
  paths = [
    rosePineGtkTheme
    pkgs.rose-pine-icon-theme
    pkgs.rose-pine-cursor
    gtkThemeApply
  ];
  passthru = {
    inherit theme;
  };
}
