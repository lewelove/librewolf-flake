# librewolf-flake

LibreWolf with declarative instances and managed policies. The flake has no
extension code of its own. It takes extension records from the caller and
merges the `policy` field of each record into the instance's browser policy.

## Usage

```nix
{
  inputs.librewolf = {
    url = "github:lewelove/librewolf-flake";
    inputs.nixpkgs.follows = "nixpkgs";
  };
}
```

```nix
{ inputs, pkgs, lib, ... }:
let
  ublock-origin = inputs.ublock.lib.ublockOrigin {
    inherit pkgs lib;
    browser = "firefox";
  };
in
{
  imports = [ inputs.librewolf.nixosModules.default ];

  librewolf = {
    enable = true;

    instances.default = {
      extensions = [ ublock-origin ];
    };

    instances.lan = { };
  };
}
```

## Outputs

| output | purpose |
| --- | --- |
| `nixosModules.default` | options, instance wrappers, home-manager wiring |
| `lib.mkBrowser` | `{ pkgs, lib } -> args -> package`, one wrapped browser |

## Instances

Each instance gets its own profile directory and its own browser package. The
package carries the merged policy of the instance's extensions, because
Firefox reads policies from the install directory and not from `/etc`.

| instance | binary | profile |
| --- | --- | --- |
| default | `librewolf` | `~/.config/librewolf` |
| other | `librewolf-<name>` | `~/.config/librewolf-<name>` |

Set `profileDir` to choose the directory yourself. The value must be absolute
and must not repeat across instances.

The wrapper starts the browser with `--profile <dir> --no-remote
--new-instance --class <binary>`. The `--class` value matches the
`startupWMClass` of the desktop entry.

## Options

| option | default | meaning |
| --- | --- | --- |
| `librewolf.enable` | `false` | Turn the module on |
| `librewolf.package` | `pkgs.librewolf-bin` | Wrapped Firefox-family package |
| `librewolf.defaultInstance` | `"default"` | Instance that gets the plain `librewolf` binary |
| `librewolf.baseArgs` | `[ ]` | Flags passed to every instance |
| `librewolf.instances.<name>.profileDir` | `null` | Absolute profile directory |
| `librewolf.instances.<name>.extensions` | `[ ]` | Extension records with a `policy` field |
| `librewolf.instances.<name>.extraArgs` | `[ ]` | Extra flags for this instance |
| `librewolf.instances.<name>.install` | `true` | Add the wrapper to `home.packages` |
| `librewolf.instances.<name>.desktopEntry` | `true` for the default instance | Render a desktop entry |
| `librewolf.instances.<name>.logOutput` | `"discard"` | `discard` or `inherit` |

## Extension records

A record is an attrset. The flake reads one field and passes the rest through.

| field | meaning |
| --- | --- |
| `policy` | Policy document merged into the browser policy, optional |

The policy key shape for Firefox is `ExtensionSettings.<addon id>` to install
the extension, and `"3rdparty".Extensions.<addon id>` for its managed
settings.
