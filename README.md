# nix-proxmark5

The [Proxmark3](https://github.com/RfidResearchGroup/proxmark3) client, firmware and flash scripts built for the **Proxmark5** (`PLATFORM=PM5`, with the battery/wireless module `BWM`), and a cross-platform BLE bridge as a fallback for the client's native BLE transport.

nixpkgs' `proxmark3` is built for the RDV4 and from a release that predates PM5 support. The PM5 code moves fast, so this flake pins a master commit and builds client and firmware from the same source: client, bootrom, fullimage and FPGA image always match.

| Output | What it is |
|---|---|
| `packages.<system>.proxmark3-pm5` | `pm3`, `proxmark3`, `pm3-flash-bootrom`, `pm3-flash-fullimage`, firmware in `share/proxmark3/firmware`, FPGA image and BWM firmware in `share/proxmark3/resources` |
| `packages.<system>.pm5-ble-bridge` | `pm5-ble-bridge`: the BWM's BLE link as a TCP port or PTY for `pm3`, a fallback for the native BLE transport |
| `packages.<system>.default` | `proxmark3-pm5` |
| `overlays.default` | both packages, built against your nixpkgs |

Systems: `aarch64-darwin`, `x86_64-linux`, `aarch64-linux`. Tested with nixpkgs 26.05 on a Proxmark5 with BWM (firmware V5) from aarch64-darwin; on Linux the checks build and run without a device. The client has its native BLE transport on both: CoreBluetooth on macOS (`pm3 -p ble:Proxmark5`), BlueZ on Linux (`pm3 -p ble:<MAC>`).

## Use

```sh
nix run github:tioan/nix-proxmark5          # pm3
nix shell github:tioan/nix-proxmark5#proxmark3-pm5 github:tioan/nix-proxmark5#pm5-ble-bridge
```

As a flake input:

```nix
inputs.proxmark5.url = "github:tioan/nix-proxmark5/v0.2.0";
inputs.proxmark5.inputs.nixpkgs.follows = "nixpkgs";

# then, for example
environment.systemPackages = [ inputs.proxmark5.packages.${pkgs.stdenv.hostPlatform.system}.proxmark3-pm5 ];
```

## Where the client keeps its files

Upstream's client keeps everything in `~/.proxmark3/` and has no option or environment variable to move it. `proxmark3-pm5` carries a small patch ([`pkgs/proxmark3-pm5-xdg.patch`](pkgs/proxmark3-pm5-xdg.patch)) that follows the [XDG Base Directory Specification](https://specifications.freedesktop.org/basedir-spec/latest/) instead, on Linux and on macOS (not `~/Library`):

| What | Where | Default |
|---|---|---|
| `preferences.json` | `$XDG_CONFIG_HOME/proxmark3/` | `~/.config/proxmark3/` |
| `history.txt`, `logs/log_*.txt` | `$XDG_STATE_HOME/proxmark3/` | `~/.local/state/proxmark3/` |
| your own `luascripts/`, `lualibs/`, `cmdscripts/`, `pyscripts/`, `dictionaries/`, `resources/` | `$XDG_DATA_HOME/proxmark3/` | `~/.local/share/proxmark3/` |

A variable that is unset, empty or holds a relative path is ignored, and the default applies. Dumps and traces are not in this table: they go to the directories set with `prefs set savepath`, by default your home directory, as before.

**An existing `~/.proxmark3/`** is not touched and nothing is lost:

- On the first start, `preferences.json` and `history.txt` are copied to their new place, once, and only when the new file is missing. The client says so (`Copied ... the old file stays`). The old files stay, so an older client keeps working.
- User scripts, dictionaries and resources are still found in `~/.proxmark3/`, after the ones in `$XDG_DATA_HOME/proxmark3/`. Move them when you like.
- Old session logs stay in `~/.proxmark3/logs/`; new ones go to the state directory.

When you no longer need `~/.proxmark3/`, delete it. `history.txt` and the session logs can contain secrets, for example the password of a `pm5 bwm wifi on --pwd ...` command. `pm3 --incognito` writes and copies no history, log or preferences file.

Lua scripts get the state directory from the new `core.sd()`; the four bundled scripts that wrote to `~/.proxmark3/logs/` (`lf_electra`, `lf_ht2_paxton`, `lf_t55xx_fix`, `lf_t55xx_multiwriter`) use it. The patch was proposed upstream and declined: [RfidResearchGroup/proxmark3#4108](https://github.com/RfidResearchGroup/proxmark3/issues/4108).

## Flash the PM5

Client and firmware must come from the same build. With the PM5 on USB (on the PM5, the port next to the button) and in boot mode:

```sh
pm3-flash-bootrom
pm3-flash-fullimage
pm3 -c "hw version"                 # no client/firmware mismatch warning
```

After the fullimage, `pm3-flash-fullimage` reconnects and also updates the FPGA (when its usercode differs from `fpga_pm5.bin`) and the BWM firmware (when it is an older release than `proxmark5_ble_wifi_module.bin`); `--no-fpga` and `--no-bwm` skip those steps. Charge the battery to at least 50 % (`hw status`) first. The fuel gauge's design capacity is set with `pm5 bwm setcap --cap 500`. See [Getting started with the PM5](https://github.com/RfidResearchGroup/proxmark3/blob/master/doc/md/PM5_Start_Here/Getting_Started_With_PM5.md).

To update only the FPGA, by hand:

```sh
pm3 -c "pm5 fpga upgrade -f fpga_pm5"   # flash; -s loads into SRAM only, a power cycle reverts
pm3 -c "hw version"                     # FPGA "Usercode... 0x… ( ok )"
```

`fpga_pm5.bin` and its `.sha512.txt` come from `share/proxmark3/resources`; the client refuses an image whose SHA-512 doesn't match. It reports `FPGA firmware upgrade successful ( … s )`. `hw version` marks the running usercode `ok`, `outdated` or `n/a` (no image to compare). Older clients called this `hw fpga config`; that command no longer exists.

> [!WARNING]
> Check the battery's polarity with a meter before you plug it into the BWM. The connector fits both ways, neither the plug nor the socket is marked, and a reversed battery can damage the BWM.

## Without a cable

**BLE**, with the client's native transport:

```sh
pm3 -p ble:Proxmark5                # macOS: by advertising name or CoreBluetooth UUID
pm3 -p ble:58:2A:BD:34:F1:82        # Linux: by MAC
pm3 --list                          # macOS: USB devices, then PM5s found over BLE
```

macOS asks once for Bluetooth access for the terminal app that runs `pm3`. With BWM power saving on, the PM5 advertises only about once a second after 30 s without a connection, so finding it can take more than one scan. Details: [PM5-BWM-USAGE.md, section 2.1](https://github.com/RfidResearchGroup/proxmark3/blob/master/doc/md/PM5_Start_Here/PM5-BWM-USAGE.md#21-native-ble-transport).

**BLE through the bridge**, where the native transport is missing or fails (bleak, works on Linux, macOS and Windows):

```sh
pm5-ble-bridge -n Proxmark5 --tcp 127.0.0.1:18888
pm3 -p tcp:127.0.0.1:18888
```

After the PM5 powers off (auto-off on USB unplug), restart the bridge.

**Wi-Fi**: set up once over USB, then connect by IP or mDNS name:

```sh
pm3 -c "pm5 bwm wifi on --ssid <ssid> --pwd <password> --hostname pm5"
pm3 -p tcp:pm5.local:18888
```

Neither BLE nor the Wi-Fi TCP server has any authentication: anyone in radio range or on the same network can send commands. Switch Wi-Fi off when you are done (`pm5 bwm wifi off`). Details: [PM5-BWM-USAGE.md](https://github.com/RfidResearchGroup/proxmark3/blob/master/doc/md/PM5_Start_Here/PM5-BWM-USAGE.md).

## Updating

Set `rev` in `pkgs/proxmark3-pm5.nix` to a newer master commit and the date in `version`, set `src.hash` to `""`, run `nix build .#proxmark3-pm5` once and paste the printed hash. `pm5-ble-bridge` takes its source from `proxmark3-pm5` and follows. Read the upstream CHANGELOG and `doc/md/PM5_Start_Here` first: a bootrom change needs `pm3-flash-bootrom` too, not only the fullimage.

```sh
nix flake check
nix fmt
```

## Credits

- [RfidResearchGroup/proxmark3](https://github.com/RfidResearchGroup/proxmark3), GPL-3.0: client, firmware, FPGA image and BWM firmware.
- `client/pm5_ble_bridge.py` by Niel Nielsen ([5560b2d](https://github.com/RfidResearchGroup/proxmark3/commit/5560b2dbbe7f9500bfb0e2187940516c148be5b4)) and Philippe Teuwen ([63063bd](https://github.com/RfidResearchGroup/proxmark3/commit/63063bd030ae0e9cd196068bdf884d4225577fb1)).

## License

The Nix expressions in this repository: MIT, see [LICENSE](LICENSE). The software they build keeps its own license (Proxmark3: GPL-3.0).
