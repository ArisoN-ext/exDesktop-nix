{
  nixConfig = {
    extra-substituters = [ "https://exdesktop-nix.cachix.org" ];
    extra-trusted-public-keys = [
      "exdesktop-nix.cachix.org-1:exba0YscrHfwNMaKsjbnlum0V9Yi2XrAvLG4uja+VRE="
    ];
  };

  inputs.nixpkgs.url = "github:nixos/nixpkgs?ref=nixos-unstable";

  outputs =
    { self, nixpkgs }:
    let
      systems = [
        "x86_64-linux"
        "aarch64-linux"
      ];
      forAllSystems = nixpkgs.lib.genAttrs systems;
      pkgsFor = system: nixpkgs.legacyPackages.${system};
    in
    {
      packages = forAllSystems (
        system:
        let
          pkgs = pkgsFor system;
        in
        {
          default = pkgs.kdePackages.callPackage ./default.nix {
            tg_owt = pkgs.telegram-desktop.unwrapped.tg_owt;
          };
        }
      );

      devShells = forAllSystems (
        system:
        let
          pkgs = pkgsFor system;
          package = self.packages.${system}.default;
        in
        {
          default = pkgs.mkShell {
            inputsFrom = [ package.unwrapped ];
            packages = with pkgs; [
              ccache
              git
            ];
            shellHook = ''
              export CMAKE_GENERATOR=Ninja
            '';
          };
        }
      );
    };
}
