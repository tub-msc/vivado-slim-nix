{
  description = "AMD Vivado ML Standard 2025.2.1, trimmed to 7-series FPGAs";

  # Pinned on purpose: the install takes ~15 min and ~55 GB of disk to build.
  # Do not make it follow another nixpkgs.
  inputs.nixpkgs.url = "github:nixos/nixpkgs/70cc4559b10a6062b05ff1af17e0add065ccaed9";

  outputs =
    { self, nixpkgs }:
    let
      pkgs = nixpkgs.legacyPackages.x86_64-linux;
      vivado = pkgs.callPackage ./vivado.nix {
        unwrapped = pkgs.callPackage ./install.nix { };
      };
    in
    {
      packages.x86_64-linux = {
        default = vivado;
        inherit vivado;
        tests = pkgs.callPackage ./tests.nix { inherit vivado; };
      };

      overlays.default = _: _: { vivado-slim = vivado; };

      devShells.x86_64-linux.default = pkgs.mkShellNoCC { packages = [ vivado ]; };

      formatter.x86_64-linux = pkgs.nixfmt-tree;

      # Cheap checks only: `nix flake check` must never build Vivado.
      checks.x86_64-linux.format = pkgs.runCommand "vivado-check-format" { } ''
        ${pkgs.lib.getExe pkgs.nixfmt} --check ${self}/*.nix
        ${pkgs.lib.getExe pkgs.shfmt} -d -i 2 ${self}/*.sh ${self}/test/*.sh
        touch $out
      '';
    };
}
