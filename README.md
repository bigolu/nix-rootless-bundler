# nix-rootless-bundler

A dependency-free nix bundler for Linux and macOS

## How it works

The entire closure for your package is put into a self-extracting archive.
When you run the executable, the extractor rewrites the store paths within
any files to match the location that the archive was extracted to. To ensure
the new path doesn't exceed the length of the old one (`/nix/store`), which 
could break a binary, a directory under `/tmp` is used.

## Usage

### Command line

```bash
nix bundle --bundler github:bigolu/nix-rootless-bundler nixpkgs#hello
```

### Flakes

```nix
{
  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixpkgs-unstable";
    nix-rootless-bundler = {
      url = "github:bigolu/nix-rootless-bundler";
      inputs = {
        nixpkgs.follows = "nixpkgs";

        # Remove development dependencies
        devshell.follows = "";
        flake-compat.follows = "";
        devshell-modules.follows = "";
      };
    };
  };

  outputs = { nixpkgs, nix-rootless-bundler, ... }:
    let
      rootlessBundler = (nix-rootless-bundler.bundlers."<system>").default;
      hello = nixpkgs.legacyPackages."<system>".hello;
      bundledHello = rootlessBundler hello;
    in
    {
      # ...
    }
}
```

## Development

- Run `./tasks/add-go-version-to-go-mod.bash` whenever `flake.lock` changes.

- Run `gomod2nix generate --with-deps` whenever `go.mod` changes.