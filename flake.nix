{
  description = "Proxmark5 for Nix: the Proxmark3 client, firmware and flash scripts built for the PM5 (PLATFORM=PM5, BWM), and a cross-platform BLE bridge";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.05";
  };

  outputs =
    { nixpkgs, ... }:
    let
      inherit (nixpkgs) lib;
      systems = [
        "aarch64-darwin"
        "x86_64-linux"
        "aarch64-linux"
      ];
      forSystems = f: lib.genAttrs systems (system: f nixpkgs.legacyPackages.${system});
      packagesFor = pkgs: rec {
        proxmark3-pm5 = pkgs.callPackage ./pkgs/proxmark3-pm5.nix { };
        pm5-ble-bridge = pkgs.callPackage ./pkgs/pm5-ble-bridge.nix { inherit proxmark3-pm5; };
        default = proxmark3-pm5;
      };
    in
    {
      packages = forSystems packagesFor;

      # For a flake that brings its own nixpkgs: pkgs.proxmark3-pm5 and
      # pkgs.pm5-ble-bridge, built against that nixpkgs.
      overlays.default = final: _prev: {
        proxmark3-pm5 = final.callPackage ./pkgs/proxmark3-pm5.nix { };
        pm5-ble-bridge = final.callPackage ./pkgs/pm5-ble-bridge.nix { };
      };

      checks = forSystems (
        pkgs:
        let
          own = packagesFor pkgs;
        in
        {
          inherit (own) proxmark3-pm5 pm5-ble-bridge;
          # The client starts, finds its firmware next to it and the bridge
          # imports bleak; no device needed.
          smoke = pkgs.runCommand "nix-proxmark5-smoke" { } ''
            export HOME=$TMPDIR
            ${own.proxmark3-pm5}/bin/proxmark3 --version > /dev/null
            test -f ${own.proxmark3-pm5}/share/proxmark3/firmware/fullimage.elf
            test -f ${own.proxmark3-pm5}/share/proxmark3/firmware/bootrom.elf
            test -f ${own.proxmark3-pm5}/share/proxmark3/resources/fpga_pm5.bin
            ${own.pm5-ble-bridge}/bin/pm5-ble-bridge --help > /dev/null
            ${lib.optionalString pkgs.stdenv.hostPlatform.isLinux ''
              # BlueZ linked in: the native BLE transport is there.
              ${pkgs.patchelf}/bin/patchelf --print-needed ${own.proxmark3-pm5}/bin/proxmark3 \
                | grep -q libbluetooth
            ''}
            ${lib.optionalString pkgs.stdenv.hostPlatform.isDarwin ''
              # CoreBluetooth linked in: the native BLE transport is there.
              ${pkgs.cctools}/bin/otool -L ${own.proxmark3-pm5}/bin/proxmark3 \
                | grep -q CoreBluetooth.framework
            ''}
            touch $out
          '';
        }
      );

      formatter = forSystems (pkgs: pkgs.nixfmt-tree);
    };
}
