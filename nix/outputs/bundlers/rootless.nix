{
  lib,
  writeClosure,
  stdenv,
  buildGoApplication
}:
let
  inherit (lib)
    pathExists
    baseNameOf
    concatStringsSep
    attrNames
    getName
    warn
    getExe'
    assertMsg
    fileset
    ;

  name = "rootless";

  makeRootlessProgram =
    {
      derivation,
      entrypoint,
      name,
    }:
    let
      inherit (stdenv) mkDerivation;

      projectRoot = ../../..;
      src = fileset.toSource {
        root = projectRoot;
        fileset = fileset.unions [
          (projectRoot + /cmd)
          (projectRoot + /go.mod)
          (projectRoot + /go.sum)
          (projectRoot + /gomod2nix.toml)
          (projectRoot + /gozip.go)
          (projectRoot + /tools.go)
        ];
      };

      gozip = buildGoApplication {
        pname = "gozip";
        version = "0.1";
        inherit src;
        pwd = src;

        # Adding these tags so the gozip executable is linked statically.
        # More info: https://mt165.co.uk/blog/static-link-go/index.html
        tags = "osusergo,netgo";
      };
    in
    mkDerivation {
      inherit name;
      dontUnpack = true;
      nativeBuildInputs = [ gozip ];

      # Structured attrs is required for unsafeDiscardReferences
      __structuredAttrs = true;
      # All the store paths required for the bundle are inside of it
      unsafeDiscardReferences.out = true;

      installPhase = ''
        # I want an empty directory to store the closure and entrypoint of
        # the input derivation. By default, the build directory contains
        # the file "env-vars" so I'll move into a different directory.
        mkdir closure
        cd closure

        readarray -t closure_store_paths <${writeClosure derivation}
        cp --recursive "''${closure_store_paths[@]}" ./
        cp ${entrypoint} entrypoint

        # So gozip can rewrite the store paths after extraction
        chmod -R +w .

        cp --dereference "$(type -P gozip)" $out
        chmod +w $out
        gozip -create $out *
      '';
    };

  getMainProgram =
    derivation:
    let
      assumedMainProgram =
        let
          packageDisplayName = derivation.meta.name or derivation.pname or derivation.name;
          assumption = getName derivation;
        in
        warn "${name}-bundler: Package ${packageDisplayName} does not have the meta.mainProgram attribute. Assuming you want '${assumption}'." assumption;

      mainProgram = derivation.meta.mainProgram or assumedMainProgram;
      mainProgramPath = getExe' derivation mainProgram;
      mainProgramExists = pathExists mainProgramPath;
    in
    assert assertMsg mainProgramExists "Main program ${mainProgramPath} does not exist";
    mainProgramPath;

  handlers = {
    app =
      drv:
      makeRootlessProgram {
        derivation = drv.program;
        entrypoint = drv.program;
        name = baseNameOf drv.program;
      };

    derivation =
      drv:
      makeRootlessProgram {
        derivation = drv;
        entrypoint = getMainProgram drv;
        name = drv.pname or drv.meta.name or drv.name;
      };
  };

  known-types = concatStringsSep ", " (attrNames handlers);
in
drv:
assert assertMsg (
  handlers ? ${drv.type}
) "unable to make a bundle for unknown type '${drv.type}'; known types: ${known-types}";
handlers.${drv.type} drv
