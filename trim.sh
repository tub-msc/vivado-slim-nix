#!/usr/bin/env bash
# Usage: trim-vivado-7series.sh INSTALL_DIR
#
# Removes the parts of a Vivado ML Standard installation that are not needed
# for 7-series designs (synthesis, implementation, bitstream, IP incl. ILA,
# xsim, hardware manager, GUI). Everything removed here was not accessed by any
# of these flows (traced with fatrace on xc7a200t designs).
set -euo pipefail
shopt -s nullglob
cd "$1"

# Version directory, e.g. 2025.2.1
v=
for d in */Vivado/; do v=${d%%/*}; done
[ -n "$v" ]

# Installer state and updater
rm -rf .xinstall xic

# Vitis, except the dotfiles that Vivado's settings64.sh sources
for f in "$v"/Vitis/*; do rm -rf "$f"; done

# Unused compilers, toolchains and third-party tools
rm -rf \
  "$v"/lnx64 \
  "$v"/gnu \
  "$v"/tps/llvm \
  "$v"/tps/boost_1_72_0 \
  "$v"/tps/lnx64/clangd-8.0.0 \
  "$v"/tps/lnx64/git-2.50.0 \
  "$v"/tps/lnx64/gcc-8.3.0 \
  "$v"/tps/lnx64/binutils-* \
  "$v"/tps/lnx64/cmake-3.24.2 \
  "$v"/tps/lnx64/jre11.0.16_1 \
  "$v"/tps/lnx64/javafx-sdk-11.0.2 \
  "$v"/tps/lnx64/jre21.0.5_11/jmods \
  "$v"/tps/lnx64/jre21.0.5_11/lib/src.zip

# Vivado parts for other families, other host OSes and Versal/Zynq tools
rm -rf \
  "$v"/Vivado/ids_lite \
  "$v"/Vivado/cli \
  "$v"/Vivado/lib/lnx64.o/veam \
  "$v"/Vivado/lib/lnx64.o/Ubuntu \
  "$v"/Vivado/lib/lnx64.o/Rhel \
  "$v"/Vivado/bin/unwrapped/lnx64.o/lopper \
  "$v"/Vivado/bin/unwrapped/lnx64.o/empyro \
  "$v"/Vivado/bin/unwrapped/lnx64.o/pdi_dbg_util

# (Keep data/xicom: hw_server loads the Digilent JTAG cable plugins from it.)
rm -rf \
  "$v"/data/embeddedsw \
  "$v"/data/simmodels \
  "$v"/data/deca \
  "$v"/data/versal \
  "$v"/data/emulation \
  "$v"/data/ml

# Routing congestion models, only for UltraScale(+) and Versal
for f in "$v"/data/parts/xilinx/common/congestion/*; do rm -rf "$f"; done

# secureip sources (for third-party simulators like Questa): keep only the
# 7-series blocks, selected by the arch tags in the cell lists.
# (xsim uses its own precompiled secureip library in data/xsim.)
s="$v"/data/secureip
keep=$(
  cat "$s"/secureip_cell.list.f "$s"/secureip_sv_cell.list.f |
    awk 'match($0, /arch=[^:]*/) {
      n = split(substr($0, RSTART + 5, RLENGTH - 5), a, ",")
      for (i = 1; i <= n; i++) if (a[i] ~ /^[aq]*(artix|kintex|spartan|virtex)7l?$/) {
        match($0, /secureip\/[^\/]*\//)
        print substr($0, RSTART + 9, RLENGTH - 10)
        break
      }
    }' | sort -u
)
for d in "$s"/*/; do
  grep -qx "$(basename "$d")" <<<"$keep" || rm -rf "$d"
done
for lf in "$s"/secureip_cell.list.f "$s"/secureip_sv_cell.list.f; do
  awk -v keep="$keep" '
    BEGIN { n = split(keep, k, "\n"); for (i = 1; i <= n; i++) K[k[i]] = 1 }
    match($0, /secureip\/[^\/]*\//) { if (!(substr($0, RSTART + 9, RLENGTH - 10) in K)) next }
    { print }' "$lf" >"$lf.tmp"
  mv "$lf.tmp" "$lf"
done
