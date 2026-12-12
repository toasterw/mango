{
  pkgs,
  wrappers,
}:
wrappers.wrappers.rofi.wrap {
  inherit pkgs;
  "config.rasi".content = pkgs.lib.mkForce ''
    ${builtins.readFile ../rofi/config.rasi}
    @theme "${../rofi/rose-pine.rasi}"
  '';
}
