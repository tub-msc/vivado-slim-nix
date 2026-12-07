# vivado-slim-nix

A Nix flake that packages **AMD Vivado ML Standard 2025.2.1** (the edition
that is free of charge and needs no license key), trimmed to what designs for
7-series FPGAs need: synthesis, implementation, bitstream, IP (incl. ILA),
xsim, hardware manager and GUI. Devices: **all Artix-7 and Spartan-7, Kintex-7
XC7K70T and XC7K160T** (what the Standard edition includes; Virtex-7 and the
larger Kintex-7 devices need the paid Enterprise edition). It does not support
other device families, Vitis, or other Vivado editions. The result is about
12 GB instead of ~52 GB for a full install.

This project is not affiliated with or endorsed by AMD. Vivado is a trademark
of AMD.

## Requirements

- x86_64-linux with Nix (flakes enabled).
- AMD's installer archive
  `FPGAs_AdaptiveSoCs_Unified_SDI_2025.2.1_0320_0604.tar` (97 GB, the
  single-file download of the AMD Unified Installer 2025.2.1 from
  <https://www.xilinx.com/support/download.html>; requires an AMD account).
  Add it to the Nix store once; you can delete the downloaded file afterwards:

  ```sh
  nix store add-file FPGAs_AdaptiveSoCs_Unified_SDI_2025.2.1_0320_0604.tar
  ```

- `/dev/fuse` in the build sandbox, so the build can mount the archive with
  ratarmount instead of extracting it. Add to `nix.conf` (on NixOS:
  `nix.settings.extra-sandbox-paths = [ "/dev/fuse" ];`):

  ```
  extra-sandbox-paths = /dev/fuse
  ```

  Without it, the build extracts the archive, which needs ~100 GB more disk.

- Disk: ~55 GB peak during the build (the untrimmed install). The build takes
  10 to 15 minutes.

## Usage

```sh
nix run github:tub-msc/vivado-slim-nix -- -mode tcl   # run vivado
nix shell github:tub-msc/vivado-slim-nix              # vivado, xvlog, xelab, xsim, hw_server, ...
nix develop github:tub-msc/vivado-slim-nix            # the same as a dev shell
```

In your own flake, use the package or the overlay, which adds `vivado-slim`:

```nix
{
  inputs.vivado-slim.url = "github:tub-msc/vivado-slim-nix";
  # No `inputs.vivado-slim.inputs.nixpkgs.follows`, see below.

  outputs = { nixpkgs, vivado-slim, ... }: {
    devShells.x86_64-linux.default =
      let pkgs = nixpkgs.legacyPackages.x86_64-linux.extend vivado-slim.overlays.default;
      in pkgs.mkShell { packages = [ pkgs.vivado-slim ]; };
  };
}
```

Every executable of Vivado's `bin/` is in the package's `bin/`; each runs in
an FHS environment (bubblewrap). The plain install is available as
`vivado.passthru.unwrapped`. The package sets `XILINX_VIVADO` (the `Vivado/`
directory of the install, e.g. for `$XILINX_VIVADO/data/verilog/src/glbl.v`)
for the tools and, via its setup hook, in `mkShell` / `nix develop`.

The tools run with `LC_NUMERIC=C`, because Vivado misparses numbers in
locales with a decimal comma (do not set `LC_ALL` to such a locale).

## Why nixpkgs is pinned

The install and the wrapper are built from the nixpkgs pinned in `flake.nix`,
so a nixpkgs update does not trigger a rebuild of the install (~15 minutes,
~55 GB). Do not make this flake's `nixpkgs` input follow yours; the overlay
does not use your nixpkgs either.

## Programming boards (udev rules)

The hardware manager needs read and write access to the JTAG cable's USB
device, which udev rules on the host can grant. AMD's own rules files in the
install make the devices writable for everyone. A narrower choice is a group,
for example `plugdev`; any other group works the same way. With `plugdev`:

```
# Digilent cables and boards (e.g. Nexys Video, Basys 3, Arty)
SUBSYSTEM=="usb", ATTRS{idVendor}=="1443", GROUP="plugdev", MODE="0660"
SUBSYSTEM=="usb", ATTRS{idVendor}=="0403", ATTRS{manufacturer}=="Digilent", GROUP="plugdev", MODE="0660"
# AMD Platform Cable USB
SUBSYSTEM=="usb", ATTRS{idVendor}=="03fd", GROUP="plugdev", MODE="0660"
```

On Debian and Ubuntu, `plugdev` exists and desktop users are members: put the
lines into `/etc/udev/rules.d/52-vivado-jtag.rules`, run
`sudo udevadm control --reload-rules` and replug the board. On NixOS, for
example:

```nix
services.udev.extraRules = ''
  # the lines above
'';
users.groups.plugdev = { };
users.users.<name>.extraGroups = [ "plugdev" ];
```

## Tests

```sh
nix build .#tests
```

runs the design in `test/` in the build sandbox (about 3 minutes): synthesis
to bitstream for xc7a200t (`flow.tcl`), IP generation (`ip.tcl`) and an xsim
simulation with unisims (`sim.sh`). `nix flake check` only checks formatting
and never builds Vivado.

## Changing devices

The installed devices are set by `Modules=` in `install-config.txt` (written
by AMD's installer: `xsetup -b ConfigGen`). `trim.sh` removes what 7-series
designs do not need; when you add other families, check that it does not
delete files they use (e.g. the routing congestion models are only used by
UltraScale and Versal).

## Credits

The idea of mounting the installer archive with ratarmount instead of
extracting it comes from DLR-FT's
[xilinx-nix-utils](https://github.com/DLR-FT/xilinx-nix-utils).

## License

Apache-2.0, see `LICENSE`. This applies to the files in this repository, not
to Vivado.
