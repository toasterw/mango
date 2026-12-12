{
  pkgs,
  wrappers,
}:
wrappers.wrappers.swaynotificationcenter.wrap {
  inherit pkgs;
  settings = pkgs.lib.importJSON ../swaync/config.json;
  stylesheet = builtins.readFile ../swaync/rose-pine.css;
}
