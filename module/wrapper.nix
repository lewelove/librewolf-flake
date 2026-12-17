{ pkgs, lib }:
{
  name,
  package ? pkgs.librewolf-bin,
  binary ? "librewolf",
  args ? [ ],
  policies ? { },
  profileDir ? null,
  profileName ? null,
  logOutput ? "discard",
}:
assert lib.assertMsg (lib.elem logOutput [
  "discard"
  "inherit"
]) "librewolf: logOutput must be \"discard\" or \"inherit\"";
assert lib.assertMsg (
  profileDir == null || profileName == null
) "librewolf: profileDir and profileName are mutually exclusive";
let
  xdgConfig = "\${XDG_CONFIG_HOME:-$HOME/.config}";

  defaultProfile =
    if profileDir != null then
      profileDir
    else if profileName != null then
      "${xdgConfig}/${profileName}"
    else
      "${xdgConfig}/librewolf";

  # Firefox policies live in the package, not in /etc, so the policy goes into
  # a copy of the wrapped browser. The nixpkgs wrapper merges our document
  # over LibreWolf's own policies.json.
  browser = if policies == { } then package else package.override { extraPolicies = policies; };

  script = ''
    set -euo pipefail

    profile="${defaultProfile}"

    args=(${lib.escapeShellArgs args})

    # --no-remote keeps each instance in its own process. --profile skips
    # profiles.ini. --class gives the window its own Wayland app id, so the
    # desktop entry matches the right instance.
    exec ${browser}/bin/${binary} \
      --profile "$profile" \
      --no-remote \
      --new-instance \
      --class "${name}" \
      "''${args[@]}" "$@"${
        lib.optionalString (logOutput == "discard") " >/dev/null 2>&1"
      }
  '';
in
pkgs.writeShellScriptBin name script
