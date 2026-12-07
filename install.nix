# The plain Vivado install (unwrapped), trimmed to 7-series.
{
  buildFHSEnv,
  ratarmount,
  requireFile,
  runCommand,
  util-linux,
}:
let
  version = "2025.2.1";

  installer = requireFile rec {
    name = "FPGAs_AdaptiveSoCs_Unified_SDI_2025.2.1_0320_0604.tar";
    hash = "sha256-nTHt15n9zrYZiHuDM33bkdDzBvwG7mA4RPlOszwB7y4=";
    message = ''
      Download the AMD Unified Installer ${version} (SFD, ${name}) from
      https://www.xilinx.com/support/download.html and add it to the Nix store:
        nix store add-file ${name}
    '';
  };

  # buildFHSEnv mounts /nix/store read-only, so bind $out writable.
  fhs = buildFHSEnv {
    name = "vivado-installer-env";
    extraBwrapArgs = [ ''--bind "$out" "$out"'' ];
  };
in
runCommand "vivado-unwrapped-${version}"
  {
    inherit version;
    nativeBuildInputs = [
      fhs
      ratarmount
      util-linux
    ];
  }
  ''
    export HOME=$PWD
    mkdir -p mnt $out
    sed "s|^Destination=.*|Destination=$out|" ${./install-config.txt} >config.txt

    # FUSE-mount the archive (needs /dev/fuse in the sandbox, and root in a new
    # user and mount namespace) instead of extracting it (~100 GB).
    unshare --user --map-root-user --mount bash -euc '
      if [ -e /dev/fuse ]; then
        ratarmount --index-folders . ${installer} mnt
      else
        tar -xf ${installer} -C mnt --no-same-owner
      fi
      vivado-installer-env mnt/*/xsetup --agree XilinxEULA,3rdPartyEULA \
        --batch Install --config config.txt
    '

    bash ${./trim.sh} $out
  ''
