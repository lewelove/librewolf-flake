{ config, lib, pkgs, ... }:
let
  cfg = config.librewolf;

  mkBrowser = import ./wrapper.nix { inherit pkgs lib; };

  # The browser only needs the policy document from an extension record.
  # Other fields, such as name or version, pass through untouched.
  extensionType = lib.types.submodule {
    options = {
      policy = lib.mkOption {
        type = lib.types.nullOr lib.types.attrs;
        default = null;
        description = "Policy document merged into the browser policy";
      };
    };

    freeformType = lib.types.attrsOf lib.types.anything;
  };

  binaryName = name: if name == cfg.defaultInstance then "librewolf" else "librewolf-${name}";

  deriveProfileName = name: if name == cfg.defaultInstance then null else "librewolf-${name}";

  # Two extensions both write ExtensionSettings and 3rdparty, so the merge must
  # go deep; a shallow merge would drop one of them.
  instancePolicies =
    instance:
    lib.foldl' lib.recursiveUpdate { } (
      lib.filter (policy: policy != null) (map (extension: extension.policy) instance.extensions)
    );
in
{
  options.librewolf = {
    enable = lib.mkEnableOption "LibreWolf instances";

    package = lib.mkOption {
      type = lib.types.package;
      default = pkgs.librewolf-bin;
      description = ''
        Wrapped Firefox-family package the instances wrap. It must accept
        `extraPolicies` through `override`, which every nixpkgs Firefox
        wrapper does.
      '';
    };

    defaultInstance = lib.mkOption {
      type = lib.types.str;
      default = "default";
      description = ''
        Instance whose binary is `librewolf` and whose profile is
        `~/.config/librewolf`. Every other instance is `librewolf-<name>` with
        `~/.config/librewolf-<name>`.
      '';
    };

    baseArgs = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [ ];
      description = "Command-line arguments passed to every instance";
    };

    instances = lib.mkOption {
      default = { };
      description = "LibreWolf instances, each with its own profile and flags";
      type = lib.types.attrsOf (
        lib.types.submodule (
          { name, config, ... }: {
            options = {
              profileDir = lib.mkOption {
                type = lib.types.nullOr lib.types.str;
                default = null;
                description = "Absolute profile directory; null derives one from the instance name";
              };

              extensions = lib.mkOption {
                type = lib.types.listOf extensionType;
                default = [ ];
                description = ''
                  Extension records. Each record's `policy` is merged into this
                  instance's browser policy, which is what installs the
                  extension and sets its managed options.
                '';
              };

              extraArgs = lib.mkOption {
                type = lib.types.listOf lib.types.str;
                default = [ ];
                description = "Additional command-line arguments";
              };

              userChrome = lib.mkOption {
                type = lib.types.nullOr (lib.types.either lib.types.lines lib.types.path);
                default = null;
                description = ''
                  CSS written to `<profile>/chrome/userChrome.css` before the
                  browser starts. The wrapper also sets
                  `toolkit.legacyUserProfileCustomizations.stylesheets` in the
                  profile `user.js`, because Firefox ignores the file without
                  that pref. Null leaves the profile alone.
                '';
              };

              forward = lib.mkOption {
                type = lib.types.bool;
                default = false;
                description = ''
                  Drop `--no-remote --new-instance` so the call forwards to the
                  running process of this profile. Use it when several
                  launchers share one profile.
                '';
              };

              install = lib.mkOption {
                type = lib.types.bool;
                default = true;
                description = "Add this instance's wrapper to home.packages";
              };

              desktopEntry = lib.mkOption {
                type = lib.types.bool;
                default = name == cfg.defaultInstance;
                description = "Render a desktop entry for this instance";
              };

              logOutput = lib.mkOption {
                type = lib.types.enum [
                  "discard"
                  "inherit"
                ];
                default = "discard";
                description = "Whether the browser's stdout/stderr is discarded or inherited";
              };

              package = lib.mkOption {
                type = lib.types.package;
                readOnly = true;
                description = "Browser package with this instance's policy and flags baked in";
              };

              binary = lib.mkOption {
                type = lib.types.str;
                readOnly = true;
                description = "Binary name of the wrapped browser";
              };
            };

            config = {
              package = mkBrowser {
                inherit (config) profileDir logOutput userChrome forward;
                name = binaryName name;
                package = cfg.package;
                profileName = deriveProfileName name;
                args = cfg.baseArgs ++ config.extraArgs;
                policies = instancePolicies config;
              };

              binary = binaryName name;
            };
          }
        )
      );
    };
  };
}
