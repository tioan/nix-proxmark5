# The Proxmark5 BLE bridge (client/pm5_ble_bridge.py). The pm3 client's
# native BLE transport (`pm3 -p ble:<MAC>`) is Linux-only (BlueZ); on macOS
# this script talks to the BWM over BLE with bleak and hands the link to
# the client as a TCP port or a PTY:
#   pm5-ble-bridge -n Proxmark5 --tcp 127.0.0.1:18888
#   pm3 -p tcp:127.0.0.1:18888
# See doc/md/PM5_Start_Here/PM5-BWM-USAGE.md, section 2.2.
#
# Kept apart from proxmark3-pm5 so the client does not pull in Python,
# bleak and pyobjc. The script comes from proxmark3-pm5's own source, so it
# always matches the pinned client and needs no hash of its own: bump
# proxmark3-pm5 and this follows.
#
# macOS asks once for Bluetooth access for the app that starts it (the
# terminal, e.g. Ghostty).
{
  lib,
  stdenvNoCC,
  python3,
  proxmark3-pm5,
}:

let
  python = python3.withPackages (ps: [ ps.bleak ]);
in
stdenvNoCC.mkDerivation {
  pname = "pm5-ble-bridge";
  inherit (proxmark3-pm5) version src;

  dontConfigure = true;
  dontBuild = true;

  installPhase = ''
    runHook preInstall
    install -Dm755 client/pm5_ble_bridge.py $out/bin/pm5-ble-bridge
    substituteInPlace $out/bin/pm5-ble-bridge \
      --replace-fail "#!/usr/bin/env python3" "#!${python.interpreter}"
    runHook postInstall
  '';

  meta = {
    description = "Bridge the Proxmark5 BWM's BLE link to a TCP port or PTY for the pm3 client";
    homepage = "https://github.com/RfidResearchGroup/proxmark3/blob/master/doc/md/PM5_Start_Here/PM5-BWM-USAGE.md";
    license = lib.licenses.gpl3Plus;
    mainProgram = "pm5-ble-bridge";
    platforms = lib.platforms.unix;
  };
}
