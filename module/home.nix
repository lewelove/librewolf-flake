{ lib, osConfig, ... }:
let
  cfg = osConfig.librewolf;

  installed = lib.filterAttrs (_: instance: instance.install) cfg.instances;

  withEntry = lib.filterAttrs (_: instance: instance.desktopEntry) cfg.instances;
in
{
  config = lib.mkIf cfg.enable {
    home.packages = lib.mapAttrsToList (_: instance: instance.package) installed;

    xdg.desktopEntries = lib.mapAttrs' (
      name: instance:
      lib.nameValuePair instance.binary {
        name = if name == cfg.defaultInstance then "LibreWolf" else "LibreWolf (${name})";
        genericName = "Web Browser";
        exec = "${instance.binary} %U";
        icon = "librewolf";
        terminal = false;
        settings.StartupWMClass = instance.binary;
        categories = [
          "Network"
          "WebBrowser"
        ];
      }
    ) withEntry;
  };
}
