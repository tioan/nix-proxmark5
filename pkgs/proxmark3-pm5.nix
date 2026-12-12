# The Proxmark3 client, firmware and flash scripts built for the Proxmark5
# (PLATFORM=PM5, Artery AT32F435/437). nixpkgs' proxmark3 builds for the
# RDV4 and from a release that predates PM5 support; the PM5 code moves fast
# (BWM, FPGA bitstream, flasher timeouts), so this pins a master commit
# instead of the last release.
#   https://github.com/RfidResearchGroup/proxmark3/tree/df01f8a9c6a8463dc9a55e427e8ad2613029dfd8
#   https://github.com/RfidResearchGroup/proxmark3/blob/master/doc/md/PM5_Start_Here/Getting_Started_With_PM5.md
#
# The firmware ends up in share/proxmark3/firmware and the FPGA image and
# BWM firmware in share/proxmark3/resources, so `pm3-flash-bootrom` and
# `pm3-flash-fullimage` (which also updates the FPGA and the BWM) match
# this client - client and fullimage must come from the same build.
#
# Settings, per the PM5 guide: PLATFORM_EXTRAS=BWM for the battery/wireless
# module (BWM link and status, power LED, auto-off on USB unplug, low
# battery beep and shutdown); the RDV4 extras (BTADDON, FPC_USART_DEV)
# clash with the PM5 and stay out. No standalone mode (disabled on the PM5
# for now), no Qt GUI (`data plot`) to keep the build small.
#
# Native BLE transport (`pm3 -p ble:Proxmark5`): on macOS the client
# Makefile turns on CoreBluetooth by itself (client/src/uart/ble_macos.m,
# -framework CoreBluetooth, Info.plist embedded for the Bluetooth
# permission prompt; SKIPBT=1 would turn it off, so it is not set). On
# Linux it needs BlueZ, linked in below. pm5-ble-bridge stays as the
# cross-platform fallback.
#
# UPDATING: set `rev` to a newer master commit and the date in `version`,
# src.hash to "", `nix build .#proxmark3-pm5` once and paste the printed
# hash. Read the CHANGELOG and doc/md/PM5_Start_Here first: a bootrom
# change needs `pm3-flash-bootrom` too, not only the fullimage.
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
    version = "4.23346-unstable-2026-12-12";

    src = fetchFromGitHub {
      owner = "RfidResearchGroup";
      repo = "proxmark3";
      rev = "df01f8a9c6a8463dc9a55e427e8ad2613029dfd8";
      hash = "sha256-YupzmjwTrkotaLyTae0HrYNGkU2anXRmijxPo7JyBGM=";
    };

    buildInputs = old.buildInputs ++ lib.optional stdenv.hostPlatform.isLinux bluez;

    meta = old.meta // {
      description = "Proxmark3 client and firmware built for the Proxmark5 (PLATFORM=PM5)";
      mainProgram = "pm3";
    };
  })
