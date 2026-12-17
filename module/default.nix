{ config, lib, options, ... }:
let
  cfg = config.librewolf;
in
{
  imports = [ ./options.nix ];

  config = lib.mkIf cfg.enable {
    assertions = [
      {
        assertion =
          let
            dirs = lib.filter (dir: dir != null) (lib.catAttrs "profileDir" (lib.attrValues cfg.instances));
          in
          lib.length dirs == lib.length (lib.unique dirs);
        message = "librewolf.instances: profileDir values must be unique";
      }
    ];

    home-manager.sharedModules = lib.mkIf (options ? home-manager) [ ./home.nix ];
  };
}
