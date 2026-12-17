{
  inputs.nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";

  outputs =
    { self, nixpkgs }:
    {
      nixosModules.default = import ./module/default.nix;

      lib.mkBrowser =
        { pkgs, lib }:
        import ./module/wrapper.nix { inherit pkgs lib; };
    };
}
