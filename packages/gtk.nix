{
  pkgs,
  rofi,
  cursorTheme ? "Bibata-Modern-Classic",
  cursorSize ? 24,
  cursorPackages ? [
    pkgs.bibata-cursors
    pkgs.whitesur-cursors
  ],
}: let
  theme = {
    gtk = "rose-pine";
    icon = "rose-pine";
    cursor = cursorTheme;
    inherit cursorSize;
    font = "Noto Sans 10";
  };

  cursorBundle = pkgs.symlinkJoin {
    name = "mango-cursor-themes";
    paths = cursorPackages;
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

  cursorHelpers = ''
    cursor_state_dir="''${HOME}/.local/state/mango"
    cursor_conf="''${cursor_state_dir}/cursor.conf"
    default_cursor_theme="${theme.cursor}"
    default_cursor_size="${toString theme.cursorSize}"

    icon_search_dirs() {
      local -a candidates=(
        "''${XDG_DATA_HOME:-''${HOME}/.local/share}/icons"
        "''${HOME}/.icons"
        "${cursorBundle}/share/icons"
      )
      if [[ -n "''${XDG_DATA_DIRS:-}" ]]; then
        local IFS=':'
        local -a xdg_dirs=()
        read -r -a xdg_dirs <<< "''${XDG_DATA_DIRS}"
        local d
        for d in "''${xdg_dirs[@]}"; do
          [[ -n "$d" ]] && candidates+=("''${d}/icons")
        done
      fi
      candidates+=(
        "/run/current-system/sw/share/icons"
        "/usr/share/icons"
      )

      local -A seen=()
      local dir
      for dir in "''${candidates[@]}"; do
        if [[ -d "$dir" && -z "''${seen[$dir]:-}" ]]; then
          seen["$dir"]=1
          printf '%s\n' "$dir"
        fi
      done
    }

    find_cursor_theme_dir() {
      local name="$1"
      local dir
      while IFS= read -r dir; do
        if [[ -d "''${dir}/''${name}/cursors" ]]; then
          printf '%s\n' "''${dir}/''${name}"
          return 0
        fi
      done < <(icon_search_dirs)
      return 1
    }

    list_cursor_themes() {
      local -A seen=()
      local dir entry name
      while IFS= read -r dir; do
        for entry in "''${dir}"/*; do
          [[ -d "''${entry}/cursors" ]] || continue
          name=$(basename "$entry")
          [[ "$name" == "default" ]] && continue
          if [[ -z "''${seen[$name]:-}" ]]; then
            seen["$name"]=1
            printf '%s\n' "$name"
          fi
        done
      done < <(icon_search_dirs) | LC_ALL=C sort
    }

    read_saved_cursor() {
      [[ -f "$cursor_conf" ]] || return 0
      local line val
      while IFS= read -r line || [[ -n "$line" ]]; do
        if [[ "$line" =~ ^[[:space:]]*cursor_theme[[:space:]]*=[[:space:]]*([^#]+) ]]; then
          val="''${BASH_REMATCH[1]}"
          val="''${val%"''${val##*[![:space:]]}"}"
          if [[ -n "$val" ]]; then
            printf '%s\n' "$val"
            return 0
          fi
        fi
      done < "$cursor_conf"
    }

    resolve_active_cursor() {
      local saved
      saved=$(read_saved_cursor)
      if [[ -n "$saved" ]] && find_cursor_theme_dir "$saved" >/dev/null 2>&1; then
        printf '%s\n' "$saved"
      else
        printf '%s\n' "$default_cursor_theme"
      fi
    }

    write_atomic() {
      local dest="$1"
      local tmp="''${dest}.tmp.$$"
      cat > "$tmp"
      mv -f "$tmp" "$dest"
    }

    apply_gtk_and_cursor() {
      local cursor_name="$1"
      local cursor_size="''${2:-$default_cursor_size}"
      local config_home="''${XDG_CONFIG_HOME:-''${HOME}/.config}"
      local data_home="''${XDG_DATA_HOME:-''${HOME}/.local/share}"

      mkdir -p "''${config_home}/gtk-3.0" "''${config_home}/gtk-4.0" "''${data_home}/icons/default"

      printf '[Settings]\ngtk-theme-name=%s\ngtk-icon-theme-name=%s\ngtk-cursor-theme-name=%s\ngtk-cursor-theme-size=%s\ngtk-font-name=%s\ngtk-application-prefer-dark-theme=1\n' \
        '${theme.gtk}' '${theme.icon}' "$cursor_name" "$cursor_size" '${theme.font}' \
        | write_atomic "''${config_home}/gtk-3.0/settings.ini"

      # Omit gtk-theme-name for GTK 4 so Libadwaita keeps its built-in widget stylesheet
      # and layers ~/.config/gtk-4.0/gtk.css color overrides cleanly on top.
      printf '[Settings]\ngtk-icon-theme-name=%s\ngtk-cursor-theme-name=%s\ngtk-cursor-theme-size=%s\ngtk-font-name=%s\ngtk-application-prefer-dark-theme=1\n' \
        '${theme.icon}' "$cursor_name" "$cursor_size" '${theme.font}' \
        | write_atomic "''${config_home}/gtk-4.0/settings.ini"

      printf '[Icon Theme]\nName=Default\nComment=Default Cursor Theme\nInherits=%s\n' \
        "$cursor_name" \
        | write_atomic "''${data_home}/icons/default/index.theme"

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
      gsettings set org.gnome.desktop.interface cursor-theme "$cursor_name" 2>/dev/null || true
      gsettings set org.gnome.desktop.interface cursor-size "$cursor_size" 2>/dev/null || true
      gsettings set org.gnome.desktop.interface font-name '${theme.font}' 2>/dev/null || true
      gsettings set org.gnome.desktop.interface color-scheme 'prefer-dark' 2>/dev/null || true

      local xcursor_path="''${XCURSOR_PATH:-''${data_home}/icons:''${HOME}/.icons}"
      case ":''${xcursor_path}:" in
        *":${cursorBundle}/share/icons:"*) ;;
        *) xcursor_path="''${xcursor_path}:${cursorBundle}/share/icons" ;;
      esac

      XCURSOR_THEME="$cursor_name" XCURSOR_SIZE="$cursor_size" XCURSOR_PATH="$xcursor_path" \
        dbus-update-activation-environment --systemd XCURSOR_THEME XCURSOR_SIZE XCURSOR_PATH 2>/dev/null || true
    }
  '';

  gtkThemeApply = pkgs.writeShellApplication {
    name = "gtk-theme-apply";
    runtimeInputs = [
      pkgs.coreutils
      pkgs.dbus
      pkgs.glib
      pkgs.mangowc
    ];
    text = ''
      ${cursorHelpers}

      saved=$(read_saved_cursor)
      active=$(resolve_active_cursor)

      # Drop stale override if a previously selected cursor theme was removed
      if [[ -n "$saved" && "$saved" != "$active" ]]; then
        rm -f "$cursor_conf"
        mmsg dispatch reload_config >/dev/null 2>&1 || true
      fi

      apply_gtk_and_cursor "$active" "$default_cursor_size"
    '';
  };

  cursorPicker = pkgs.writeShellApplication {
    name = "cursor-picker";
    runtimeInputs = [
      rofi
      pkgs.coreutils
      pkgs.dbus
      pkgs.glib
      pkgs.libnotify
      pkgs.mangowc
      pkgs.xcur2png
    ];
    text = ''
      ${cursorHelpers}

      cache_dir="''${XDG_CACHE_HOME:-''${HOME}/.cache}/cursor-picker"
      mkdir -p "$cache_dir"

      preview_for_theme() {
        local name="$1"
        local theme_dir
        theme_dir=$(find_cursor_theme_dir "$name") || return 1

        local cursor_file=""
        local candidate
        for candidate in left_ptr default arrow top_left_arrow; do
          if [[ -f "''${theme_dir}/cursors/''${candidate}" ]]; then
            cursor_file="''${theme_dir}/cursors/''${candidate}"
            break
          fi
        done
        [[ -n "$cursor_file" ]] || return 1

        local real_cursor path_hash
        real_cursor=$(readlink -f "$cursor_file" 2>/dev/null || printf '%s' "$cursor_file")
        read -r path_hash _ < <(printf '%s' "$real_cursor" | sha256sum)
        local key="''${name//\//__}"
        local cache_png="''${cache_dir}/''${key}-''${path_hash:0:16}.png"

        if [[ ! -f "$cache_png" || "$real_cursor" -nt "$cache_png" ]]; then
          local tmpdir tmp_out xcur_pid=""
          tmpdir=$(mktemp -d)
          tmp_out="''${cache_png}.tmp.''${BASHPID}"
          trap '[[ -n "''${xcur_pid:-}" ]] && kill "$xcur_pid" 2>/dev/null || true; rm -rf -- "''${tmpdir:-}" "''${tmp_out:-}"' EXIT
          trap 'exit 130' INT
          trap 'exit 143' TERM

          xcur2png -d "$tmpdir" -c "''${tmpdir}/cursor.conf" "$cursor_file" >/dev/null 2>&1 &
          xcur_pid=$!
          if wait "$xcur_pid"; then
            xcur_pid=""
            local best_png=""
            local best_diff=999999
            local size png_path diff
            while read -r size _ _ png_path _; do
              [[ "$size" =~ ^[0-9]+$ ]] || continue
              [[ -f "$png_path" ]] || png_path="''${tmpdir}/''${png_path}"
              [[ -f "$png_path" ]] || continue
              diff=$(( size > 32 ? size - 32 : 32 - size ))
              if (( diff < best_diff )); then
                best_diff=$diff
                best_png="$png_path"
              fi
            done < "''${tmpdir}/cursor.conf"

            if [[ -n "$best_png" ]]; then
              cp -f "$best_png" "$tmp_out"
              mv -f "$tmp_out" "$cache_png"
            fi
          else
            xcur_pid=""
          fi
          rm -rf -- "$tmpdir" "$tmp_out"
          trap - EXIT INT TERM
        fi

        if [[ -f "$cache_png" ]]; then
          printf '%s\n' "$cache_png"
          return 0
        fi
        return 1
      }

      select_cursor() {
        local chosen="$1"
        if ! find_cursor_theme_dir "$chosen" >/dev/null 2>&1; then
          printf 'cursor-picker: cursor theme %s not found\n' "$chosen" >&2
          exit 1
        fi

        mkdir -p "$cursor_state_dir"
        printf '# Managed by cursor-picker (run cursor-picker --reset to restore Nix default)\ncursor_theme=%s\n' \
          "$chosen" \
          | write_atomic "$cursor_conf"

        apply_gtk_and_cursor "$chosen" "$default_cursor_size"
        mmsg dispatch reload_config >/dev/null 2>&1 || true

        if [[ -t 1 ]]; then
          printf 'Cursor theme set to %s\n' "$chosen"
        else
          notify-send "Cursor Theme" "Switched to ''${chosen}" 2>/dev/null || true
        fi
      }

      usage() {
        printf '%s\n' \
          'Usage: cursor-picker [OPTIONS | THEME]' \
          "" \
          'Switch cursor themes live across MangoWC, GTK 3/4, and Xcursor.' \
          "" \
          'Options:' \
          '  -l, --list       List installed cursor themes' \
          '      --current    Print the currently active cursor theme' \
          '      --set THEME  Switch directly to THEME without opening rofi' \
          '      --reset      Remove override and restore declarative Nix default' \
          '  -h, --help       Show this help message'
      }

      case "''${1:-}" in
        -h|--help)
          usage
          exit 0
          ;;
        -l|--list)
          list_cursor_themes
          exit 0
          ;;
        --current)
          resolve_active_cursor
          exit 0
          ;;
        --reset)
          rm -f "$cursor_conf"
          apply_gtk_and_cursor "$default_cursor_theme" "$default_cursor_size"
          mmsg dispatch reload_config >/dev/null 2>&1 || true
          if [[ -t 1 ]]; then
            printf 'Cursor theme reset to default (%s)\n' "$default_cursor_theme"
          else
            notify-send "Cursor Theme" "Reset to default (''${default_cursor_theme})" 2>/dev/null || true
          fi
          exit 0
          ;;
        --set)
          if [[ -z "''${2:-}" ]]; then
            printf 'cursor-picker: --set requires a theme name\n' >&2
            exit 1
          fi
          select_cursor "$2"
          exit 0
          ;;
        "")
          ;;
        -*)
          printf 'cursor-picker: unknown option %s\n' "$1" >&2
          usage >&2
          exit 1
          ;;
        *)
          select_cursor "$1"
          exit 0
          ;;
      esac

      mapfile -t themes < <(list_cursor_themes)
      if (( ''${#themes[@]} == 0 )); then
        notify-send "Cursor Picker" "No cursor themes found" 2>/dev/null || true
        exit 0
      fi

      active=$(resolve_active_cursor)
      active_idx=-1
      for i in "''${!themes[@]}"; do
        if [[ "''${themes[$i]}" == "$active" ]]; then
          active_idx=$i
          break
        fi
      done

      rofi_args=(
        -dmenu
        -i
        -no-custom
        -show-icons
        -format i
        -p "Cursor"
      )
      if (( active_idx >= 0 )); then
        rofi_args+=(-a "$active_idx" -selected-row "$active_idx")
      fi

      idx=$(
        for theme_name in "''${themes[@]}"; do
          if icon=$(preview_for_theme "$theme_name"); then
            printf '%s\0icon\x1f%s\n' "$theme_name" "$icon"
          else
            printf '%s\n' "$theme_name"
          fi
        done | rofi "''${rofi_args[@]}"
      ) || exit 0

      [[ "$idx" =~ ^[0-9]+$ ]] && (( idx < ''${#themes[@]} )) || exit 0
      select_cursor "''${themes[$idx]}"
    '';
  };
in
  pkgs.symlinkJoin {
    name = "rose-pine-gtk-bundle";
    paths = [
      rosePineGtkTheme
      pkgs.rose-pine-icon-theme
      cursorBundle
      gtkThemeApply
      cursorPicker
    ];
    passthru = {
      inherit theme cursorPackages cursorBundle;
    };
  }
