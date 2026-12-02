# nix-proxmark5

The [Proxmark3](https://github.com/RfidResearchGroup/proxmark3) client, firmware and flash scripts built for the **Proxmark5** (`PLATFORM=PM5`, with the battery/wireless module `BWM`), and a BLE bridge to use it without a cable on macOS.

nixpkgs' `proxmark3` is built for the RDV4 and from a release that predates PM5 support. The PM5 code moves fast, so this flake pins a master commit and builds client and firmware from the same source: client, bootrom, fullimage and FPGA image always match.

| Output | What it is |
|---|---|
| `packages.<system>.proxmark3-pm5` | `pm3`, `proxmark3`, `pm3-flash-bootrom`, `pm3-flash-fullimage`, firmware in `share/proxmark3/firmware`, FPGA image and BWM firmware in `share/proxmark3/resources` |
| `packages.<system>.pm5-ble-bridge` | `pm5-ble-bridge`: the BWM's BLE link as a TCP port or PTY for `pm3` |
| `packages.<system>.default` | `proxmark3-pm5` |
| `overlays.default` | both packages, built against your nixpkgs |

Systems: `aarch64-darwin`, `x86_64-linux`, `aarch64-linux`. Tested with nixpkgs 26.05 on a Proxmark5 with BWM (firmware V5) from aarch64-darwin; on Linux the checks build and run without a device. On Linux the client is linked against BlueZ, which turns on its native BLE transport (`pm3 -p ble:<MAC>`).

## Use

```sh
nix run github:tioan/nix-proxmark5          # pm3
nix shell github:tioan/nix-proxmark5#proxmark3-pm5 github:tioan/nix-proxmark5#pm5-ble-bridge
```

As a flake input:

```nix
inputs.proxmark5.url = "github:tioan/nix-proxmark5/v0.1.0";
inputs.proxmark5.inputs.nixpkgs.follows = "nixpkgs";

# then, for example
environment.systemPackages = [ inputs.proxmark5.packages.${pkgs.stdenv.hostPlatform.system}.proxmark3-pm5 ];
```

## Flash the PM5

Client and firmware must come from the same build. With the PM5 on USB (on the PM5, the port next to the button):

```sh
pm3-flash-bootrom
pm3-flash-fullimage
pm3 -c "script run update_fpga"     # when the FPGA image changed
pm3 -c "hw version"                 # no client/firmware mismatch warning
```

`script run update_fpga_and_bwm` also sets the fuel gauge's design capacity (`hw bwm setcap --cap 500`) and updates the BWM firmware; the PM5 guide asks for at least 50 % battery first. See [Getting started with the PM5](https://github.com/RfidResearchGroup/proxmark3/blob/master/doc/md/PM5_Start_Here/Getting_Started_With_PM5.md).

> [!WARNING]
> Check the battery's polarity with a meter before you plug it into the BWM. The connector fits both ways, neither the plug nor the socket is marked, and a reversed battery can damage the BWM.

## Without a cable

**BLE on macOS** (the client's native BLE transport is Linux-only):

```sh
pm5-ble-bridge -n Proxmark5 --tcp 127.0.0.1:18888
pm3 -p tcp:127.0.0.1:18888
```

macOS asks once for Bluetooth access for the terminal app that starts the bridge. After the PM5 powers off (auto-off on USB unplug), restart the bridge.

**Wi-Fi**: set up once over USB, then connect by IP or mDNS name:

```sh
pm3 -c "hw bwm wifi --ssid <ssid> --pwd <password> --hostname pm5"
pm3 -p tcp:pm5.local:18888
```

Neither BLE nor the Wi-Fi TCP server has any authentication: anyone in radio range or on the same network can send commands. Switch Wi-Fi off when you are done (`hw bwm wifi --stop`). Details: [PM5-BWM-USAGE.md](https://github.com/RfidResearchGroup/proxmark3/blob/master/doc/md/PM5_Start_Here/PM5-BWM-USAGE.md).

## Updating

Set `rev` in `pkgs/proxmark3-pm5.nix` to a newer master commit and the date in `version`, set `src.hash` to `""`, run `nix build .#proxmark3-pm5` once and paste the printed hash. `pm5-ble-bridge` takes its source from `proxmark3-pm5` and follows. Read the upstream CHANGELOG and `doc/md/PM5_Start_Here` first: a bootrom or FPGA change needs those flashed too, not only the fullimage.

```sh
nix flake check
nix fmt
```

## Credits

- [RfidResearchGroup/proxmark3](https://github.com/RfidResearchGroup/proxmark3), GPL-3.0: client, firmware, FPGA image and BWM firmware.
- `client/pm5_ble_bridge.py` by Niel Nielsen ([5560b2d](https://github.com/RfidResearchGroup/proxmark3/commit/5560b2dbbe7f9500bfb0e2187940516c148be5b4)) and Philippe Teuwen ([63063bd](https://github.com/RfidResearchGroup/proxmark3/commit/63063bd030ae0e9cd196068bdf884d4225577fb1)).

## License

The Nix expressions in this repository: MIT, see [LICENSE](LICENSE). The software they build keeps its own license (Proxmark3: GPL-3.0).
