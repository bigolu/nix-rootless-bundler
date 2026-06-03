{
  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixpkgs-unstable";
    devshell = { url = "github:numtide/devshell"; inputs.nixpkgs.follows = "nixpkgs"; };
    flake-compat.url = "https://git.lix.systems/lix-project/flake-compat/archive/main.tar.gz";
    devshell-modules.url = "github:bigolu/devshell-modules";
    flake-utils.url = "github:numtide/flake-utils";

    gomod2nix = {
      url = "github:nix-community/gomod2nix";
      inputs = {
        nixpkgs.follows = "nixpkgs";
        flake-utils.follows = "flake-utils";
      };
    };
  };

  outputs =
    inputs:
    inputs.flake-utils.lib.eachDefaultSystem (
      system:
      {
        devShells.dev = 
          inputs.devshell.legacyPackages.${system}.mkShell
            (import ./nix/outputs/devshells/dev.nix {inherit system inputs;});

        checks.bundler-rootless = 
          inputs.nixpkgs.legacyPackages.${system}.callPackage
            (import ./nix/outputs/checks/bundler-rootless.nix {inherit system inputs;})
            {};

        bundlers.rootless = 
          inputs.nixpkgs.legacyPackages.${system}.callPackage
            ./nix/outputs/bundlers/rootless.nix
            { inherit (inputs.gomod2nix.legacyPackages.${system}) buildGoApplication; };
      }
    );
}
