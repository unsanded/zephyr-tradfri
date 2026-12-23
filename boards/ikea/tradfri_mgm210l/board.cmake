# Copyright (c) 2026 zephyr-tradfri contributors
# SPDX-License-Identifier: Apache-2.0

board_runner_args(jlink "--device=EFR32MG21AxxxF1024")
include(${ZEPHYR_BASE}/boards/common/jlink.board.cmake)

board_runner_args(silabs_commander "--device=${CONFIG_SOC}")
include(${ZEPHYR_BASE}/boards/common/silabs_commander.board.cmake)

board_runner_args(openocd)
include(${ZEPHYR_BASE}/boards/common/openocd.board.cmake)

# pyOCD requires the Silabs MG21 CMSIS pack to be installed first
# (see doc/hardware.md, "pyOCD"). The target below matches the A010 die
# confirmed in IKEA MG21 hardware (RODRET E2201); the MGM210L module's die
# (A010 vs A020) is unconfirmed, so edit this if yours differs.
board_runner_args(pyocd "--target=efr32mg21a010f1024im32")
include(${ZEPHYR_BASE}/boards/common/pyocd.board.cmake)
