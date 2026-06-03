{inputs, system}:
{
  runCommand,
  testers,
  hello,
  lib,
  ...
}:
let
  inherit (lib) getExe;
  inherit (testers) testEqualContents;

  helloExe = getExe hello;
  bundledHello = inputs.self.bundlers.${system}.rootless hello;
in
testEqualContents {
  assertion = "Output of bundled hello matches unbundled hello";
  expected = runCommand "expected" { } ''
    ${helloExe} >$out
  '';
  actual = runCommand "actual" { } ''
    ${bundledHello} >$out
  '';
}
