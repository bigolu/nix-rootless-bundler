#!/usr/bin/env nix-shell
#! nix-shell -i bash
#! nix-shell --packages bash perl

set -o errexit
set -o nounset
set -o pipefail
shopt -s nullglob
shopt -s inherit_errexit

version="$(
  nix eval \
    --impure --raw --expr \
    '(import nix/flake-compat.nix).inputs.nixpkgs.legacyPackages.${builtins.currentSystem}.go.version'
)"
perl -wsi -pe '
  $count += s{(toolchain go).*}{$1$version}g;
  END { die "failed to substitute" if $count != 1 }
' -- -version="$version" go.mod
