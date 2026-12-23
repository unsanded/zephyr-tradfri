# zephyr-tradfri

Zephyr RTOS board support for IKEA TRÅDFRI Zigbee modules, with the long-term
goal of running custom Zigbee firmware on salvaged TRÅDFRI hardware.

## Target hardware

TRÅDFRI products are built around a small number of reusable Zigbee modules.
This project currently targets the newest one:

| Module | Chip | Core | Flash / RAM | Used in |
|---|---|---|---|---|
| **MGM210L** | Silicon Labs MGM210L (EFR32MG21, Series 2) | Cortex-M33 @ 80 MHz | 1024 KB / 96 KB | Newer bulbs and accessories (2020+), e.g. LED1923R5 GU10 |
| ICC-1 / ICC-A-1 | Silicon Labs EFR32MG1P132F256GM32 (Series 1) | Cortex-M4 | 256 KB / 32 KB | Older bulbs, 5-button remote, PIR sensor (2016–2020) |

The MGM210L module is the primary target because EFR32MG21 (Series 2) is well
supported in upstream Zephyr. Both modules expose SWD pads and can be flashed
with a J-Link or OpenOCD.

## Repository layout

```
zephyr/module.yml               West module definition (contributes boards/)
boards/ikea/tradfri_mgm210l/   Board: TRADFRI MGM210L module (EFR32MG21)
boards/ikea/ikea_mg21_remote/  Board: unidentified IKEA MG21 remote PCB
doc/hardware.md                Module pinout, memory map, flashing, pyOCD setup
doc/zigbee-plan.md             Analysis of Zigbee stack options on EFR32MG21
```

## Building

The samples are Zephyr's own (`samples/...` in the zephyr repo); you build
them against this board. Two ways to wire this repository into your build:

### As a west module (recommended)

This repo is a Zephyr west module (`zephyr/module.yml` contributes its
`boards/` folder). Add it to your application manifest's `west.yml`:

```yaml
manifest:
  projects:
    - name: zephyr-tradfri
      url: https://github.com/unsanded/zephyr-tradfri
      revision: main
      path: modules/zephyr-tradfri
```

Then `west update` and build any Zephyr sample — no extra flags needed:

```sh
west build -b tradfri_mgm210l samples/hello_world
west build -b tradfri_mgm210l samples/net/openthread/shell
```

### Via BOARD_ROOT (alternative)

```sh
west build -b tradfri_mgm210l <sample> -- -DBOARD_ROOT=$PWD
```

Both tested on Zephyr main (4.5.99) with Zephyr SDK 1.0.1.

The Silabs 802.15.4 radio driver needs precompiled RAIL/OpenThread libraries
from the `hal_silabs` module. After `west update`, fetch them once:

```sh
west blobs fetch -l ".*librail_efr32xg21_gcc_release.*" -a hal_silabs
west blobs fetch -l ".*libsl_openthread.a" -a hal_silabs
```

(Only needed for radio builds; plain `hello_world` needs no blobs.)

### Verified builds

| Sample | Board | Result |
|---|---|---|
| `samples/hello_world` | `tradfri_mgm210l` | OK — app links at `0x0` into the 976 KiB `slot0_partition` |
| `samples/net/openthread/shell` | `tradfri_mgm210l` | OK — full radio stack (RAIL, 802.15.4 driver, protimer, HFXO); 465 KiB flash, ~94/96 KiB RAM (tight) |
| `samples/hello_world` | `ikea_mg21_remote` | OK — plain (no console yet) and with a console-UART overlay proving the documented enable steps |
| `samples/net/ieee802154/sniffer` | either | Fails on Zephyr main due to an **upstream** driver issue (unconditional OpenThread include); fails identically on the in-tree `slwrb4180a` reference board |

Flashing uses `west flash -r jlink` (or `silabs_commander`, `openocd` — the
latter needs a Series 2 capable OpenOCD fork, or `pyocd` once the Silabs MG21
pack is installed — see `doc/hardware.md`). See `doc/hardware.md` for SWD
wiring, flash layouts, and **back up the stock firmware before first erase**.

## Status

- [x] Hardware research (MGM210L pinout, clocks, memory map; RODRET E2201 chip ID)
- [x] Zephyr board definition for `tradfri_mgm210l` (build-verified)
- [x] Zephyr board definition for `ikea_mg21_remote` (build-verified; pinout pending PCB tracing)
- [x] West module packaging (`zephyr/module.yml`, build-verified without `BOARD_ROOT`)
- [ ] On-hardware bring-up (console UART, SWD flash, backup/restore)
- [ ] 802.15.4 radio smoke test (blocked by upstream driver issue)
- [ ] Zigbee stack decision (see `doc/zigbee-plan.md`)

## References

- [basilfx/TRADFRI-Hacking](https://github.com/basilfx/TRADFRI-Hacking) — module
  teardowns, pinouts, flashing notes
- [Krazubu/TinkeringWithTradfri](https://github.com/Krazubu/TinkeringWithTradfri)
  — MGM210L (Series 2) hacking guide
- [Zephyr Silabs board docs](https://docs.zephyrproject.org/latest/boards/silabs/index.html)

## Warning

TRÅDFRI modules run on 3.3 V and are **not** 5 V tolerant. Never connect a
debugger or serial adapter to a module that is installed in a mains-powered
device; power the module from an isolated 3.3 V supply while flashing.
Flashing custom firmware voids the device warranty and can brick the module.
