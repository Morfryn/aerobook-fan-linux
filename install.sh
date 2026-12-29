#!/bin/sh
# Installs or updates aerobook-fan.   sudo sh install.sh [--force]
# Removes it:                         sudo sh install.sh --uninstall
set -e
cd "$(dirname "$0")"
BIN=/usr/local/sbin/aerobook-fan
UNIT=/etc/systemd/system/aerobook-fan.service
DMI=${DMI:-/sys/class/dmi/id}

[ "$(id -u)" = 0 ] || { echo "Run it as root: sudo sh install.sh"; exit 1; }

if [ "$1" = --uninstall ]; then
    systemctl disable --now aerobook-fan.service || true   # on exit the script gives the fan back to the EC
    rm -f "$BIN" "$UNIT"
    systemctl daemon-reload
    echo "Removed. If you added ec_sys.write_support=Y to the kernel command line, you can take it out."
    exit 0
fi

board=$(cat "$DMI/board_name" 2>/dev/null || true)
bios=$(cat "$DMI/bios_version" 2>/dev/null || true)
echo "Board: ${board:-unknown}   BIOS: ${bios:-unknown}"
case "$board/$bios" in
    "AeroBook Plus/"*SU156SWR100*) ;;
    *) if [ "$1" != --force ]; then
           echo "This is not the AeroBook Plus 15.6 (SU156SWR100) this was written for."
           echo "On another machine EC register 0x10 may do something completely different: stopping."
           echo "If you have checked your EC firmware, use --force."
           exit 1
       fi ;;
esac

install -m 755 aerobook-fan "$BIN"
install -m 644 aerobook-fan.service "$UNIT"
systemctl daemon-reload
systemctl enable aerobook-fan.service
systemctl restart aerobook-fan.service
sleep 3
if systemctl is-active --quiet aerobook-fan.service; then
    journalctl -u aerobook-fan -n 3 --no-pager
    echo "Done."
else
    journalctl -u aerobook-fan -n 5 --no-pager
    echo "The service is not running. Most likely the kernel command line needs"
    echo "ec_sys.write_support=Y: see README.md, then reboot."
    exit 1
fi
