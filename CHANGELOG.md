# Changelog

## v0.2.2 – 2026-12-13

Lua scripts get a state directory.

- `proxmark3-pm5`: `core.sd()` for Lua scripts; the bundled scripts use the state directory.

## v0.2.1 – 2026-12-12

XDG paths.

- `proxmark3-pm5` uses XDG paths instead of `~/.proxmark3`.
- README: update the PM5 FPGA by hand with `pm5 fpga upgrade`.
- AGENTS.md: the XDG Base Directory spec is mandatory.

## v0.2.0 – 2026-12-12

Native macOS BLE transport.

- `proxmark3-pm5` follows proxmark3 master (`df01f8a`, was `8a2ea651f`), which has a native CoreBluetooth BLE transport: `pm3 -p ble:Proxmark5` works on macOS without `pm5-ble-bridge`. The bridge stays as the cross-platform fallback.
- `pm3-flash-fullimage` now updates the FPGA and the BWM firmware (V10) by itself; the `update_fpga` scripts are gone and the BWM commands moved from `hw bwm` to `pm5 bwm`.

## v0.1.0 – 2026-12-02

Initial release: `proxmark3-pm5` and `pm5-ble-bridge`.
