{ inputs, system, }:
{ extraModulesPath, pkgs, ... }:
{
  imports = [
    "${extraModulesPath}/locale.nix"
    ./modules/vscode.nix
  ]
  ++ (with inputs.devshell-modules.devshellModules; [
    minimal
    autocomplete
    state
    gcRoot
  ]);

  gcRoot.roots.flake.inputs = inputs;

  devshell = {
    packagesFrom = [
      (inputs.gomod2nix.legacyPackages.${system}.mkGoEnv {
        pwd = ../../..;
        inherit (pkgs) go;
      })
    ];

    packages = [
      inputs.gomod2nix.packages.${system}.default
    ];

    startup = {
      repl-overlay.text = ''
        export NIX_CONFIG="
          ''${NIX_CONFIG:-}
          extra-repl-overlays = $PRJ_ROOT/nix/repl-overlay.nix
        "
      '';

      go.text = ''
        # Binary names could conflict between projects so store them in a
        # project-specific directory.
        export GOBIN="$PRJ_DATA_DIR/go-bin"
        export PATH="''${GOBIN}''${PATH:+:$PATH}"
      '';
    };
  };
}
