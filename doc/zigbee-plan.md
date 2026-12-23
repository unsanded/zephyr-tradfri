# Zigbee on the MGM210L: stack options and plan

The end goal is **custom Zigbee firmware** on the TRADFRI MGM210L module.
This document analyzes the realistic paths, because the choice affects how
the Zephyr board work should be used. Status: research as of 2026-12; the
board files in this repo are verified by build (see README), the stack
conclusions are analysis, not hands-on results.

## The hard constraint

Zephyr has **no in-tree Zigbee stack**. What exists:

- IEEE 802.15.4 radio drivers (including `silabs,efr32-ieee802154` for the
  EFR32MG21 — enabled and build-verified with this board)
- OpenThread (Thread mesh) support
- Zigbee (ZBOSS) exists only in Nordic's nRF Connect SDK, as **precompiled
  libraries for nRF52/nRF53/nRF54** — there is no EFR32 port, and modern
  ZBOSS is not open source (only a 2012-era "ZBOSS v1.0" mirror exists).

Zigbee and Thread share the same 802.15.4 radio but are **not interoperable**
at the network layer: a Thread device cannot join a Zigbee network (Zigbee2MQTT,
ZHA, TRADFRI gateway) and vice versa.

## Options

### 1. EmberZNet (Silicon Labs native Zigbee stack) — not Zephyr

The proven path for custom TRADFRI firmware (e.g.
[agendek78/mg1_repeater](https://github.com/agendek78/mg1_repeater) on the
older MG1 module). EmberZNet PRO runs on the Simplicity SDK (Simplicity
Studio / VS Code), supports EFR32MG21 Series 2, implements full Zigbee 3.0,
and joins existing Zigbee networks.

- Pros: the only realistic way to get **actual Zigbee interoperability** on
  this hardware today; mature; vendor-supported.
- Cons: not Zephyr; Silabs ecosystem (Eclipse-based tooling, own app
  framework). Silabs' "Simplicity SDK for Zephyr" downstream
does not bring EmberZNet to Zephyr.

### 2. Zephyr + OpenThread — works today, but it is Thread

Build-verified with this board (`samples/net/openthread/shell` links and fits:
465 KiB flash, ~94 KiB of 96 KiB RAM — tight). Useful if the goal is "custom
mesh firmware on cheap hardware" rather than Zigbee compatibility. Thread
devices join Thread networks (e.g. via an OpenThread border router), not
Zigbee ones.

### 3. Zephyr + ZBOSS — blocked without a commercial license

A ZBOSS port to EFR32MG21 would require:

1. **ZBOSS libraries built for ARMv8-M (Cortex-M33)** — only DSR Corporation
   (ZBOSS vendor) can provide these; the Nordic-distributed binaries are
   Cortex-M4 (nRF) only. This is a commercial licensing conversation, not a
   coding task.
2. **An OSIF platform layer** (the OS abstraction ZBOSS talks to): timers,
   critical sections, semaphores, NV storage read/write, random — portable
   work, comparable to Nordic's `nrf/subsys/zigbee/osif`.
3. **A radio abstraction**: ZBOSS expects its own MAC/radio interface
   (on Nordic it binds to the nRF 802.15.4 driver). On EFR32 this means either
   binding ZBOSS to Zephyr's `ieee802154` driver API or to Silabs RAIL
   directly — the riskiest and least documented part.
4. Zigbee certification considerations if the result ever leaves hobby use.

Conclusion: technically plausible but gated on item 1; not a hobby-scale
project.

### 4. Zephyr + hand-written Zigbee stack on raw 802.15.4

Writing a Zigbee PRO stack (APS, ZDO, ZCL, security, mesh routing) on top of
the 802.15.4 driver is a multi-year effort. Not realistic; listed only for
completeness. Raw 802.15.4 sniffing/injection itself is possible — note that
as of Zephyr main (2026-12) the new Silabs 802.15.4 driver unconditionally
includes OpenThread headers, so raw samples like
`samples/net/ieee802154/sniffer` currently fail to build **on in-tree Silabs
boards too** (verified against `slwrb4180a`); this is an upstream issue, not a
board definition problem.

## Recommendation

1. **Use the board files now** for Zephyr bring-up (UART, GPIO, radio,
   OpenThread) — they are verified and RTOS-appropriate groundwork.
2. **For real Zigbee firmware**, plan on **EmberZNet (option 1)** on the same
   module; the hardware notes in `doc/hardware.md` (SWD, memory map,
   bootloader variants, USERDATA warning) apply unchanged.
3. **Track** Zephyr Zigbee stack developments and Silabs' Zephyr SDK; if a
   maintained Zigbee stack for EFR32 appears in Zephyr, this board is ready
   for it.
4. Revisit option 3 only if a ZBOSS license for Cortex-M33 becomes available.

## Suggested roadmap

- [x] MGM210L board definition, build-verified (hello_world, OpenThread shell)
- [ ] Hardware bring-up on a real module: console UART, SWD flashing, backup/restore
- [ ] 802.15.4 radio smoke test (once the upstream driver include issue is fixed)
- [ ] Decide stack: EmberZNet for Zigbee, or OpenThread for Thread
- [ ] First custom firmware application on the chosen stack
