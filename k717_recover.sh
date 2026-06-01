#!/bin/bash
# K717 SWD Recovery Script — works with WB32FQ95 (STM32F1 compatible)
# Usage:
#   ./k717_recover.sh test       — verify ST-Link can see the chip
#   ./k717_recover.sh backup     — read current firmware to backup_current.bin
#   ./k717_recover.sh flash      — flash the freshly-built default firmware
#   ./k717_recover.sh verify     — confirm flash succeeded

set -e

FIRMWARE="/home/osallam/rk_k717_firmware/.build/et_k717_default.bin"
BACKUP="/home/osallam/k717_backup_current.bin"

OPENOCD_BASE="openocd -f interface/stlink.cfg \
  -c 'transport select hla_swd' \
  -c 'adapter speed 100' \
  -f target/stm32f1x.cfg"

case "${1:-help}" in
  test)
    echo "🔍 Testing ST-Link connection to chip..."
    sudo openocd -f interface/stlink.cfg \
      -c 'transport select hla_swd' \
      -c 'adapter speed 100' \
      -f target/stm32f1x.cfg \
      -c 'init; reset halt; mdw 0xE0042000; exit' \
      || { echo "❌ Connection failed. Check wiring."; exit 1; }
    echo "✅ ST-Link sees the chip!"
    ;;

  backup)
    echo "💾 Backing up current firmware to $BACKUP ..."
    sudo openocd -f interface/stlink.cfg \
      -c 'transport select hla_swd' \
      -c 'adapter speed 100' \
      -f target/stm32f1x.cfg \
      -c "init; reset halt; flash read_bank 0 $BACKUP 0 0x40000; exit"
    ls -lh "$BACKUP"
    echo "✅ Backup saved (256KB)"
    ;;

  flash)
    if [[ ! -f "$FIRMWARE" ]]; then
      echo "❌ Firmware not found: $FIRMWARE"
      exit 1
    fi
    echo "🔥 Flashing $FIRMWARE ..."
    sudo openocd -f interface/stlink.cfg \
      -c 'transport select hla_swd' \
      -c 'adapter speed 100' \
      -f target/stm32f1x.cfg \
      -c "program $FIRMWARE 0x08000000 verify reset exit"
    echo "✅ Flash + verify done. Disconnect ST-Link, plug keyboard via USB."
    ;;

  verify)
    echo "🔬 Reading first 64 bytes of flash..."
    sudo openocd -f interface/stlink.cfg \
      -c 'transport select hla_swd' \
      -c 'adapter speed 100' \
      -f target/stm32f1x.cfg \
      -c 'init; reset halt; mdb 0x08000000 64; exit'
    ;;

  *)
    echo "Usage: $0 {test|backup|flash|verify}"
    echo ""
    echo "Recovery sequence:"
    echo "  1. ./k717_recover.sh test    (verify connection)"
    echo "  2. ./k717_recover.sh backup  (save current — safety)"
    echo "  3. ./k717_recover.sh flash   (write new firmware)"
    echo "  4. Disconnect ST-Link, plug keyboard USB"
    ;;
esac
