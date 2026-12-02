# The Proxmark3 client, firmware and flash scripts built for the Proxmark5
# (PLATFORM=PM5, Artery AT32F435/437). nixpkgs' proxmark3 builds for the
# RDV4 and from a release that predates PM5 support; the PM5 code moves fast
# (BWM, FPGA bitstream, flasher timeouts), so this pins a master commit
# instead of the last release.
#   https://github.com/RfidResearchGroup/proxmark3/tree/8a2ea651f9fa6c9ca06160226a00bcf4a80f9973
#   https://github.com/RfidResearchGroup/proxmark3/blob/master/doc/md/PM5_Start_Here/Getting_Started_With_PM5.md
#
# The firmware ends up in share/proxmark3/firmware, so `pm3-flash-bootrom`,
# `pm3-flash-fullimage` and the FPGA image (`script run update_fpga`) all
# match this client - client and fullimage must come from the same build.
#
# Settings, per the PM5 guide: PLATFORM_EXTRAS=BWM for the battery/wireless
# module (BWM link and status, power LED, auto-off on USB unplug, low
# battery beep and shutdown); the RDV4 extras (BTADDON, FPC_USART_DEV)
# clash with the PM5 and stay out. No standalone mode (disabled on the PM5
# for now), no Qt GUI (`data plot`) to keep the build small. On Linux the
# client is linked against BlueZ, which turns on its native BLE transport
# (`pm3 -p ble:<MAC>`); macOS has none and uses pm5-ble-bridge instead.
#
# UPDATING: set `rev` to a newer master commit and the date in `version`,
# src.hash to "", `nix build .#proxmark3-pm5` once and paste the printed
# hash. Read the CHANGELOG and doc/md/PM5_Start_Here first: a bootrom or
# FPGA change needs those flashed too, not only the fullimage.
{
  lib,
  stdenv,
  proxmark3,
  bluez,
  fetchFromGitHub,
}:

(proxmark3.override {
  hardwarePlatform = "PM5";
  hardwarePlatformExtras = "BWM";
  standalone = "";
  withGui = false;
}).overrideAttrs
  (old: {
    pname = "proxmark3-pm5";
    version = "4.23346-unstable-2026-12-02";

    src = fetchFromGitHub {
      owner = "RfidResearchGroup";
      repo = "proxmark3";
      rev = "8a2ea651f9fa6c9ca06160226a00bcf4a80f9973";
      hash = "sha256-QSZhnsiaijqmH5Cfr1TlkWEeYycLCpvHr7hdCLKRnxQ=";
    };

    buildInputs = old.buildInputs ++ lib.optional stdenv.hostPlatform.isLinux bluez;

    meta = old.meta // {
      description = "Proxmark3 client and firmware built for the Proxmark5 (PLATFORM=PM5)";
      mainProgram = "pm3";
    };
  })
