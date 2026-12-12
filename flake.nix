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

            # XDG paths: the client keeps its state in the XDG places and
            # never creates ~/.proxmark3.
            pm3=${own.proxmark3-pm5}/bin/proxmark3
            unset XDG_CONFIG_HOME XDG_STATE_HOME XDG_DATA_HOME
            cd $TMPDIR

            # fresh HOME: defaults
            mkdir h1
            HOME=$TMPDIR/h1 $pm3 -c "prefs show" > h1.out 2>&1
            test ! -e h1/.proxmark3
            test -f h1/.config/proxmark3/preferences.json
            test -f h1/.local/state/proxmark3/history.txt
            test -n "$(ls h1/.local/state/proxmark3/logs)"

            # absolute XDG variables are used, a relative one is ignored
            mkdir h2
            HOME=$TMPDIR/h2 XDG_CONFIG_HOME=$TMPDIR/xc XDG_STATE_HOME=rel/state \
              $pm3 -c "prefs show" > h2.out 2>&1
            test ! -e h2/.proxmark3
            test -f xc/proxmark3/preferences.json
            test ! -e rel
            test -f h2/.local/state/proxmark3/history.txt

            # an existing ~/.proxmark3: preferences and history are copied,
            # the old files stay, user scripts are found in both places
            mkdir -p h3/.proxmark3/luascripts h3/.local/share/proxmark3/luascripts
            cp h1/.config/proxmark3/preferences.json h3/.proxmark3/preferences.json
            echo "legacy-history-line" > h3/.proxmark3/history.txt
            touch h3/.proxmark3/luascripts/legacy_script.lua \
              h3/.local/share/proxmark3/luascripts/xdg_script.lua
            cp h3/.proxmark3/preferences.json h3/preferences.before
            HOME=$TMPDIR/h3 $pm3 -c "script list" > h3.out 2>&1
            cmp h3/.proxmark3/preferences.json h3/preferences.before
            cmp h3/.proxmark3/preferences.json h3/.config/proxmark3/preferences.json
            grep -q legacy-history-line h3/.proxmark3/history.txt
            grep -q legacy-history-line h3/.local/state/proxmark3/history.txt
            grep -q legacy_script h3.out
            grep -q xdg_script h3.out

            # Lua scripts get the state directory
            mkdir -p h6/.local/share/proxmark3/luascripts
            echo 'print("STATE=" .. core.sd())' > h6/.local/share/proxmark3/luascripts/state_dir.lua
            HOME=$TMPDIR/h6 $pm3 -c "script run state_dir" > h6.out 2>&1
            grep -q "STATE=$TMPDIR/h6/.local/state/proxmark3/" h6.out

            # --incognito writes and copies nothing
            mkdir -p h4/.proxmark3
            echo "secret-history-line" > h4/.proxmark3/history.txt
            cp h1/.config/proxmark3/preferences.json h4/.proxmark3/preferences.json
            HOME=$TMPDIR/h4 $pm3 --incognito -c "prefs show" > h4.out 2>&1
            test ! -e h4/.config
            test ! -e h4/.local
            mkdir h5
            HOME=$TMPDIR/h5 $pm3 --incognito -c "prefs show" > h5.out 2>&1
            test -z "$(ls -A h5)"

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
