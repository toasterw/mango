{pkgs}: let
  baseConfig = ../hyprlock/hyprlock.conf;
in
  pkgs.writeShellApplication {
    name = "hyprlock";
    runtimeInputs = [
      pkgs.coreutils
      pkgs.wlr-randr
      pkgs.jq
    ];
    text = ''
      state_dir="''${XDG_STATE_HOME:-''${HOME}/.local/state}/mango/wallpapers"
      if [[ -n "''${XDG_RUNTIME_DIR:-}" && -d "''${XDG_RUNTIME_DIR}" ]]; then
        runtime_dir="''${XDG_RUNTIME_DIR}"
      else
        runtime_dir="/tmp/hyprlock-$(id -u)"
        install -d -m 700 "$runtime_dir"
      fi
      runtime_conf="''${runtime_dir}/hyprlock-runtime.conf"
      tmp_conf=$(mktemp "''${runtime_dir}/hyprlock-runtime.XXXXXX.conf")
      trap 'rm -f "$tmp_conf"' EXIT

      emit_bg() {
        local monitor="$1"
        local img="$2"
        printf 'background {\n'
        if [[ -n "$monitor" ]]; then
          printf '    monitor = %s\n' "$monitor"
        else
          printf '    monitor =\n'
        fi
        if [[ -n "$img" && -r "$img" ]]; then
          local escaped_img="''${img//#/##}"
          printf '    path = %s\n' "$escaped_img"
          printf '    blur_passes = 3\n'
          printf '    blur_size = 7\n'
          printf '    brightness = 0.75\n'
        fi
        printf '    color = rgb(191724)\n'
        printf '}\n\n'
      }

      {
        printf 'source = %s\n\n' "${baseConfig}"

        mapfile -t outputs < <(wlr-randr --json 2>/dev/null | jq -r '.[] | select(.enabled) | .name' || true)

        default_img=""
        if [[ -r "''${state_dir}/default" ]]; then
          default_img=$(readlink -f "''${state_dir}/default" 2>/dev/null || true)
        fi

        if (( ''${#outputs[@]} > 0 )); then
          for out in "''${outputs[@]}"; do
            img=""
            if [[ -r "''${state_dir}/''${out}" ]]; then
              img=$(readlink -f "''${state_dir}/''${out}" 2>/dev/null || true)
            fi
            if [[ -z "$img" || ! -r "$img" ]]; then
              img="$default_img"
            fi
            emit_bg "$out" "$img"
          done
        else
          emit_bg "" "$default_img"
        fi
      } > "$tmp_conf"

      mv -f "$tmp_conf" "$runtime_conf"
      trap - EXIT

      exec "${pkgs.hyprlock}/bin/hyprlock" --config "$runtime_conf" "$@"
    '';
  }
