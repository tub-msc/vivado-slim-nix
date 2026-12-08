# The Vivado tools in bin/, each run inside an FHS environment.
{
  buildFHSEnv,
  dejavu_fonts,
  makeFontsConf,
  runCommand,
  writeShellScript,
  unwrapped,
}:
let
  vivado = "${unwrapped}/${unwrapped.version}/Vivado";

  fhs = buildFHSEnv {
    name = "vivado-env";
    targetPkgs =
      pkgs: with pkgs; [
        # Libraries that Vivado, its bundled libraries and its JRE need but
        # the install does not bundle (from ldd).
        ncurses
        ncurses5 # the install bundles ncurses 5 only for SuSE
        zlib
        libuuid
        libpng
        pixman
        libx11
        libxext
        libxi
        libxrender
        libxtst

        fontconfig # loaded by the JRE at runtime
        gcc # xelab compiles the simulation kernel with /usr/bin/gcc
        hostname # used by AMD's setupEnv.sh
      ];
    profile = ''
      export XILINX_VIVADO=${vivado}
      # Vivado misparses numbers in locales with a decimal comma.
      export LC_NUMERIC=C
      # The ld.so.cache lists libraries by soname only, so it misses e.g.
      # libtinfo.so.5, a symlink to libncursesw.so.5.
      export LD_LIBRARY_PATH=/usr/lib
      # The host's font configuration lists font directories that are not
      # visible in here; without fonts, the GUI fails to start.
      export FONTCONFIG_FILE=${makeFontsConf { fontDirectories = [ dejavu_fonts ]; }}
    '';
    # Our own os-release instead of the host's: AMD's scripts read it, and on
    # e.g. Debian the host's is a relative link that is broken in here. Any ID
    # but rhel, suse or ubuntu keeps their default library setup.
    extraBuildCommands = ''
      printf '%s\n' NAME=NixOS ID=nixos 'PRETTY_NAME="NixOS (Vivado FHS environment)"' \
        >$out/etc/os-release
    '';
    runScript = "env";
  };

  # One launcher for all tools: bin/<tool> are symlinks to it.
  launcher = writeShellScript "vivado-launcher" ''
    exec ${fhs}/bin/vivado-env ${vivado}/bin/"''${0##*/}" "$@"
  '';
in
runCommand "vivado-${unwrapped.version}"
  {
    passthru = { inherit unwrapped; };
    meta.mainProgram = "vivado";
  }
  ''
    mkdir -p $out/bin $out/nix-support
    for f in ${vivado}/bin/*; do
      if [ -f "$f" ] && [ -x "$f" ]; then ln -s ${launcher} $out/bin/''${f##*/}; fi
    done
    echo "export XILINX_VIVADO=${vivado}" >$out/nix-support/setup-hook
  ''
