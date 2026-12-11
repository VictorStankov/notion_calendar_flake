{
  inputs = {
    utils.url = "github:numtide/flake-utils";
  };
  outputs =
    {
      self,
      nixpkgs,
      utils,
    }:
    let
      system = "x86_64-linux";
      pkgs = import nixpkgs {
        inherit system;
        config.allowUnfreePredicate = pkg: nixpkgs.lib.getName pkg == "notion-calendar";
      };
    in
    {
      packages.${system} = {
        notion-calendar = pkgs.callPackage ./package.nix { };
        default = self.packages.${system}.notion-calendar;
      };

      overlays.default = final: prev: {
        notion-calendar = final.callPackage ./package.nix { };
      };
    }
    // utils.lib.eachDefaultSystem (
      system:
      let
        pkgs = nixpkgs.legacyPackages.${system};
      in
      {
        devShell = pkgs.mkShell {
          buildInputs = with pkgs; [
          ];
        };
      }
    );
}
