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
# XDG paths (proxmark3-pm5-xdg.patch): the client reads only $HOME and keeps
# everything in ~/.proxmark3 (PM3_USER_DIRECTORY, compile-time); no option or
# environment variable moves it (checked at df01f8a, 2026-12-12), so a patch
# is the only way. The patch moves preferences.json to $XDG_CONFIG_HOME/proxmark3,
# history.txt and logs/ to $XDG_STATE_HOME/proxmark3, and searches
# $XDG_DATA_HOME/proxmark3 (then the old ~/.proxmark3) for user luascripts,
# lualibs, cmdscripts, dictionaries and resources, and gives Lua scripts the
# state directory as core.sd(). Preferences and history of
# an existing ~/.proxmark3 are copied once. It is made against the pinned rev:
# when `nix build` says a hunk failed after an update, redo it on the new rev.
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

    patches = (old.patches or [ ]) ++ [ ./proxmark3-pm5-xdg.patch ];

    buildInputs = old.buildInputs ++ lib.optional stdenv.hostPlatform.isLinux bluez;

    meta = old.meta // {
      description = "Proxmark3 client and firmware built for the Proxmark5 (PLATFORM=PM5)";
      mainProgram = "pm3";
    };
  })
