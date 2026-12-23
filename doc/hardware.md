# MGM210L module hardware notes

Hardware reference for the IKEA TRÅDFRI **MGM210L** Zigbee module targeted by
the `tradfri_mgm210l` board. Much of this is consolidated from the community
reverse-engineering effort; see the references at the bottom.

## The module

| Property | Value |
|---|---|
| Module | Silicon Labs MGM210L (off-the-shelf module, not IKEA-custom) |
| SoC | EFR32MG21 (Mighty Gecko Series 2) — sources conflict on whether units contain the **A010** (10 dBm) or **A020** (20 dBm) die; see [TX power](#tx-power-a010-vs-a020) |
| Core | ARM Cortex-M33 @ 80 MHz (with FPU, TrustZone-M) |
| Flash / RAM | 1024 KiB / 96 KiB |
| Crystal | 38.4 MHz (HFXO); **no** 32.768 kHz crystal |
| Radio | 2.4 GHz IEEE 802.15.4 (Zigbee/Thread), BLE 5.0 |
| External flash | None (unlike the older ICC-1 module) |
| Antenna | PCB antenna; pads for a U.FL connector are present |

## Pinout (18-pin module)

| Pin | Name | Function | Pin | Name | Function |
|---|---|---|---|---|---|
| 1 | PA01 | SWCLK | 10 | PD00 | GPIO |
| 2 | PA02 | SWDIO | 11 | RESETn | Reset |
| 3 | PA03 | SWV / TDO | 12 | GND | |
| 4 | PA04 | TDI | 13 | VDD | 3.3 V supply |
| 5 | DEC | Decoupling | 14 | GND | |
| 6 | GND | | 15 | PC02 | GPIO |
| 7 | PC00 | PTI_SYNC | 16 | PC03 | GPIO |
| 8 | PC01 | PTI_DATA | 17 | PC04 | GPIO |
| 9 | PD01 | GPIO | 18 | PC05 | GPIO |

Free GPIOs for applications: **PD00, PD01, PC02–PC05** (PA03/PA04 are best
reserved for SWO/TDI debug).

**The module is 3.3 V only and not 5 V tolerant.**

## SWD connection (flashing/debugging)

| Debug probe | Module pin |
|---|---|
| SWCLK | PA01 (pin 1) |
| SWDIO | PA02 (pin 2) |
| SWO (optional) | PA03 (pin 3) |
| RESETn | RESETn (pin 11) |
| GND | GND (pins 6/12/14) |
| VCC | VDD (pin 13), 3.3 V |

Tool notes:

- **J-Link** works with Simplicity Commander or `JLink.exe -If SWD -Device EFR32MG21AxxxF1024`.
  The board's `board.cmake` configures the Zephyr `jlink` runner with this device.
- **OpenOCD** needs the Series 2 capable fork
  ([knieriem/openocd-efm32-series2](https://github.com/knieriem/openocd-efm32-series2));
  mainline OpenOCD does not support EFR32 Series 2.
- `west flash -r silabs_commander` is also wired up in `board.cmake`.

## Memory map

| Region | Address | Size | Notes |
|---|---|---|---|
| Main flash | `0x00000000` | 1024 KiB | Stock layout: bootloader `0x0–0x3FFF`, application at `0x4000` |
| RAM | `0x20000000` | 96 KiB | |
| FLASH_USERDATA | `0x0FE00000` | 1 KiB | **Stores the TRADFRI device model**, used for Zigbee identification. Outside main flash; a main-flash erase does not touch it, but wiping it makes zigbee2mqtt report an "unsupported device". Do not erase. |
| FLASH_DEVINFO | `0x0FE08000` | 1 KiB | Factory data (chip model) |

## Flash layouts

The board defaults to a **full-erase layout** (application linked at `0x0`),
the approach proven on this exact module by the
[MG21DOOM](https://github.com/marciopocebon/MG21DOOM) project:

```
0x00000000  slot0_partition  976 KiB  application (zephyr,code-partition)
0x000F4000  storage_partition 48 KiB  NVS / settings
0x00100000  end of flash
```

**Back up the stock firmware before first erase** (read the full 1 MiB over
SWD to a file), so the device can always be restored.

### Variant: preserve the stock bootloader

The stock IKEA Gecko Bootloader occupies `0x0–0x3FFF` and chain-loads the
application at `0x4000` (community tools such as the USERDATA restore images
are flashed there). To keep it, change the partitions in
`tradfri_mgm210l.dts` to:

```dts
boot_partition: partition@0 {
	compatible = "zephyr,mapped-partition";
	reg = <0x0 DT_SIZE_K(16)>;
	label = "bootloader";
	read-only;
};

slot0_partition: partition@4000 {
	compatible = "zephyr,mapped-partition";
	reg = <0x4000 DT_SIZE_K(960)>;
	label = "image-0";
};

storage_partition: partition@f4000 {
	compatible = "zephyr,mapped-partition";
	reg = <0xf4000 DT_SIZE_K(48)>;
	label = "storage";
};
```

(`zephyr,code-partition = &slot0_partition` and
`CONFIG_USE_DT_CODE_PARTITION=y` already link the app into whatever
`slot0_partition` says.) Note this depends on the stock bootloader accepting
your image; if it enforces signature checks, use the default full-erase
layout instead.

## Clocks

- The module's single **38.4 MHz crystal** matches the xg21 HFXO default, so
  no frequency override is needed. The board includes
  `clock-hfrcodpll.dtsi`: the 80 MHz system clock is DPLL-locked to the HFXO,
  which also clocks the radio.
- There is **no 32.768 kHz crystal**, so `clock-lfxo.dtsi` is deliberately not
  included; all low-frequency clocks (RTCC, watchdog, sleep timer) run from
  the internal **LFRCO**. The `ieee802154` node therefore omits `sleep-clock`
  (optional per its binding).
- `ctune = <140>` on `&hfxo` is a starting point; adjust per module if the
  radio is off-frequency.

## TX power (A010 vs A020)

Community sources disagree on whether TRADFRI MGM210L modules contain the
EFR32MG21**A010** (10 dBm max) or **A020** (20 dBm max) die — the modules look
identical. The board uses the in-tree `efr32mg21a020f1024im32` SoC definition
(same flash/RAM/peripherals; only max TX power differs). Default 802.15.4 TX
power is low, so bring-up is unaffected. If your module is an A010 and you
plan high-power TX, cap it in an application overlay:

```dts
&radio {
	pa-max-power-dbm = <10>;
	pa-initial-power-dbm = <10>;
};
```

## Console UART

The board routes **USART0 TX → PC02 (pin 15), RX → PC03 (pin 16)** at
115200 8N1 (Series 2 DBUS routing allows any pin; edit
`tradfri_mgm210l-pinctrl.dtsi` to match your wiring).

## Safety

- Never connect a debugger or UART adapter to a module installed in a
  mains-powered device. Power the module from an isolated 3.3 V supply while
  flashing.
- Flashing custom firmware voids the warranty and can brick the module
  (recoverable over SWD with a backup).

## References

- [basilfx/TRADFRI-Hacking](https://github.com/basilfx/TRADFRI-Hacking) —
  module teardowns, pinouts, MODULES.md
- [Krazubu/TinkeringWithTradfri](https://github.com/Krazubu/TinkeringWithTradfri) —
  MGM210L (Series 2) hardware, memory map, OpenOCD and firmware notes
- [MG21DOOM](https://github.com/marciopocebon/MG21DOOM) — custom firmware
  running on the MGM210L (full-erase, app at 0x0)
- [Silabs MGM210L datasheet](https://www.silabs.com/documents/public/data-sheets/mgm210l-datasheet.pdf)
- [AN1303 — EFR32 SWD programming](https://www.silabs.com/documents/public/application-notes/an1303-efr32-dci-swd-programming.pdf)
  (lock/unlock, USERDATA access)
