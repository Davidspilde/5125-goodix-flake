{
  description = "Goodix 27c6:5125 fingerprint reader on NixOS, without firmware flashing";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";

  outputs =
    { self, nixpkgs }:
    let
      pkgs = nixpkgs.legacyPackages.x86_64-linux;
    in
    {
      packages.x86_64-linux.default = pkgs.callPackage ./package.nix { };
      checks.x86_64-linux.default = self.packages.x86_64-linux.default;
      nixosModules.default = ./module.nix;
      formatter.x86_64-linux = pkgs.nixfmt;
    };
}
