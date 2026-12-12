{
  pkgs,
  wrappers,
  hyprlock,
}:
let
  wlopm = "${pkgs.wlopm}/bin/wlopm";
  pgrep = "${pkgs.procps}/bin/pgrep";
  id = "${pkgs.coreutils}/bin/id";
  isLocked = "${pgrep} -U \"$(${id} -u)\" -x hyprlock >/dev/null";

  lockScript = pkgs.writeShellApplication {
    name = "swayidle-lock";
    runtimeInputs = [
      pkgs.coreutils
      pkgs.procps
      pkgs.util-linux
    ];
    text = ''
      uid=$(id -u)
      if pgrep -U "$uid" -x hyprlock >/dev/null; then
        exit 0
      fi

      if [[ -n "''${XDG_RUNTIME_DIR:-}" && -d "''${XDG_RUNTIME_DIR}" ]]; then
        lock_dir="''${XDG_RUNTIME_DIR}"
      else
        lock_dir="/tmp/swayidle-''${uid}"
        install -d -m 700 "$lock_dir"
      fi

      exec 9>"''${lock_dir}/hyprlock.lock"
      if ! flock -n 9; then
        exit 0
      fi

      if pgrep -U "$uid" -x hyprlock >/dev/null; then
        exit 0
      fi

      "${hyprlock}/bin/hyprlock" >/dev/null 2>&1 9>&- &
      hyprlock_pid=$!

      # Wait for the wrapper script to exec the real hyprlock binary (and allow
      # it to acquire ext-session-lock-v1) before releasing swayidle -w's inhibitor.
      for ((i = 0; i < 30; i++)); do
        if ! kill -0 "$hyprlock_pid" 2>/dev/null; then
          break
        fi
        exe=$(readlink -f "/proc/''${hyprlock_pid}/exe" 2>/dev/null || true)
        if [[ "$exe" == */bin/hyprlock ]]; then
          sleep 0.3
          break
        fi
        sleep 0.1
      done
    '';
  };

  lockCmd = "${lockScript}/bin/swayidle-lock";
in
wrappers.wrappers.swayidle.wrap {
  inherit pkgs;
  timeouts = [
    {
      timeout = 30;
      command = "${isLocked} && ${wlopm} --off '*'";
      resumeCommand = "${isLocked} && ${wlopm} --on '*'";
    }
    {
      timeout = 120;
      command = "${wlopm} --off '*'";
      resumeCommand = "${wlopm} --on '*'";
    }
    {
      timeout = 150;
      command = lockCmd;
    }
  ];
  events = {
    before-sleep = lockCmd;
    after-resume = "${wlopm} --on '*'";
    lock = lockCmd;
    unlock = "${wlopm} --on '*'";
  };
}
