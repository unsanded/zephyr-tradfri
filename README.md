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
boards/ikea/tradfri_mgm210l/   Out-of-tree Zephyr board definition (MGM210L)
doc/hardware.md                Module pinout, memory map, flashing instructions
doc/zigbee-plan.md             Analysis of Zigbee stack options on EFR32MG21
```

## Status

- [x] Hardware research (MGM210L pinout, clocks, memory map)
- [ ] Zephyr board definition for `tradfri_mgm210l` (in progress, see PRs)
- [ ] Build verification of a basic sample (blinky / shell)
- [ ] 802.15.4 radio bring-up
- [ ] Zigbee stack decision (see `doc/zigbee-plan.md`)

## Building (once board files land)

The board is defined out-of-tree. Point Zephyr at this repository via
`BOARD_ROOT`:

```sh
west build -b tradfri_mgm210l <sample> -- -DBOARD_ROOT=$PWD
```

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
