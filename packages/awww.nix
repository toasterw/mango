{
  pkgs,
  rofi,
}: let
  gridTheme = "${../rofi}/wallpaper-picker.rasi";

  thumbKeyHelper = ''
    wallpaper_dir="''${HOME}/Pictures/Wallpapers"
    cache_dir="''${XDG_CACHE_HOME:-''${HOME}/.cache}/wallpaper-picker"

    find_wallpapers() {
      find -L "$wallpaper_dir" -type f \
        \( -iname '*.png' -o -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.webp' -o -iname '*.gif' \) \
        -print0
    }

    thumb_path_for() {
      local rel="$1"
      local key="''${rel//\//__}"
      key="''${key//%/_}"
      printf '%s/%s.jpg' "$cache_dir" "$key"
    }
  '';

  wallpaperThumb = pkgs.writeShellApplication {
    name = "wallpaper-thumb";
    runtimeInputs = [
      pkgs.vips
      pkgs.coreutils
    ];
    text = ''
      src="$1"
      dst="$2"
      tmp="''${dst}.tmp.$$.jpg"
      if VIPS_CONCURRENCY=1 vipsthumbnail "$src" -s 512x512 -o "''${tmp}[Q=85,strip]" 2>/dev/null; then
        mv -f "$tmp" "$dst"
      else
        rm -f "$tmp"
      fi
    '';
  };

  wallpaperThumbs = pkgs.writeShellApplication {
    name = "wallpaper-thumbs";
    runtimeInputs = [
      wallpaperThumb
      pkgs.coreutils
      pkgs.findutils
    ];
    text = ''
      ${thumbKeyHelper}
      mkdir -p "$wallpaper_dir" "$cache_dir"

      mapfile -d "" -t files < <(find_wallpapers)

      missing=()
      for img in "''${files[@]}"; do
        rel="''${img#"''${wallpaper_dir}/"}"
        thumb=$(thumb_path_for "$rel")
        if [[ ! -f "$thumb" || "$img" -nt "$thumb" ]]; then
          missing+=("$img" "$thumb")
        fi
      done

      if (( ''${#missing[@]} > 0 )); then
        printf '%s\0' "''${missing[@]}" | xargs -0 -n 2 -P "$(nproc)" wallpaper-thumb
      fi
    '';
  };

  awwwStart = pkgs.writeShellApplication {
    name = "awww-start";
    runtimeInputs = [
      pkgs.awww
      pkgs.coreutils
      wallpaperThumbs
    ];
    text = ''
      run_thumbs=1
      run_restore=1
      for arg in "$@"; do
        case "$arg" in
          --no-thumbs)
            run_thumbs=0
            ;;
          --no-restore)
            run_restore=0
            ;;
          *)
            printf 'awww-start: unknown option: %s\n' "$arg" >&2
            exit 1
            ;;
        esac
      done

      if ! awww query >/dev/null 2>&1; then
        awww-daemon --no-cache </dev/null >/dev/null 2>&1 &
        for ((i = 0; i < 50; i++)); do
          if awww query >/dev/null 2>&1; then
            break
          fi
          sleep 0.1
        done
      fi

      if ! awww query >/dev/null 2>&1; then
        printf 'awww-start: timed out waiting for awww-daemon\n' >&2
        exit 1
      fi

      if (( run_restore == 1 )); then
        restored=0
        if awww restore >/dev/null 2>&1; then
          query_out=$(awww query 2>/dev/null || true)
          if [[ "$query_out" == *"image:"* ]]; then
            restored=1
          fi
        fi
        if (( restored == 0 )); then
          awww clear 191724
        fi
      fi

      if (( run_thumbs == 1 )); then
        nice -n 19 wallpaper-thumbs </dev/null >/dev/null 2>&1 &
      fi
    '';
  };

  wallpaperPicker = pkgs.writeShellApplication {
    name = "wallpaper-picker";
    runtimeInputs = [
      pkgs.awww
      awwwStart
      wallpaperThumbs
      rofi
      pkgs.wlr-randr
      pkgs.jq
      pkgs.vips
      pkgs.coreutils
      pkgs.findutils
      pkgs.libnotify
    ];
    text = ''
      ${thumbKeyHelper}
      state_dir="''${XDG_STATE_HOME:-''${HOME}/.local/state}/mango/wallpapers"

      mkdir -p "$wallpaper_dir" "$cache_dir" "$state_dir"

      mapfile -d "" -t files < <(find_wallpapers | sort -z)

      if (( ''${#files[@]} == 0 )); then
        notify-send "Wallpaper Picker" "No wallpapers found in ''${wallpaper_dir}"
        exit 0
      fi

      wallpaper-thumbs

      labels=()
      thumbs=()
      for img in "''${files[@]}"; do
        rel="''${img#"''${wallpaper_dir}/"}"
        labels+=("''${rel%.*}")
        thumbs+=("$(thumb_path_for "$rel")")
      done

      idx=$(
        for i in "''${!files[@]}"; do
          icon="''${thumbs[$i]}"
          [[ -f "$icon" ]] || icon="''${files[$i]}"
          printf '%s\0icon\x1f%s\n' "''${labels[$i]}" "$icon"
        done | rofi -dmenu -i -no-custom -show-icons -format i -p "Wallpaper" -theme "${gridTheme}"
      ) || exit 0
      [[ "$idx" =~ ^[0-9]+$ ]] && (( idx < ''${#files[@]} )) || exit 0

      selected="''${files[$idx]}"

      mapfile -t outputs < <(wlr-randr --json | jq -r '.[] | select(.enabled) | .name')

      target="All"
      if (( ''${#outputs[@]} > 1 )); then
        target=$(
          printf '%s\n' "All" "''${outputs[@]}" | rofi -dmenu -i -no-custom -p "Monitor"
        ) || exit 0
        [[ -n "$target" ]] || exit 0
      fi

      if ! awww query >/dev/null 2>&1; then
        awww-start --no-thumbs --no-restore
      fi

      if [[ "$target" == "All" ]]; then
        mapfile -t target_outputs < <(awww query --json 2>/dev/null | jq -r '.[][]?.name // empty' 2>/dev/null || true)
        if (( ''${#target_outputs[@]} == 0 && ''${#outputs[@]} > 0 )); then
          target_outputs=("''${outputs[@]}")
        fi
        if (( ''${#target_outputs[@]} > 0 )); then
          for out in "''${target_outputs[@]}"; do
            awww img --transition-type none --resize crop --fill-color 191724 --outputs "$out" "$selected"
          done
        else
          awww img --transition-type none --resize crop --fill-color 191724 "$selected"
        fi
      else
        awww img --transition-type none --resize crop --fill-color 191724 --outputs "$target" "$selected"
      fi

      sync_lock_image() {
        local src="$1"
        local dest="$2"
        local ext="''${src##*.}"
        case "''${ext,,}" in
          png|jpg|jpeg|webp)
            ln -sfn "$src" "$dest"
            ;;
          *)
            local tmp="''${dest}.tmp.$$.png"
            if vips copy "$src" "$tmp" 2>/dev/null; then
              mv -f "$tmp" "$dest"
            else
              rm -f "$tmp"
              ln -sfn "$src" "$dest"
            fi
            ;;
        esac
      }

      if [[ "$target" == "All" ]]; then
        sync_lock_image "$selected" "''${state_dir}/default"
        for out in "''${outputs[@]}"; do
          sync_lock_image "$selected" "''${state_dir}/''${out}"
        done
      else
        sync_lock_image "$selected" "''${state_dir}/''${target}"
        if [[ ! -e "''${state_dir}/default" ]]; then
          sync_lock_image "$selected" "''${state_dir}/default"
        fi
      fi
    '';
  };
in
  pkgs.symlinkJoin {
    name = "awww-wrapped";
    paths = [
      pkgs.awww
      wallpaperThumbs
      awwwStart
      wallpaperPicker
    ];
  }
