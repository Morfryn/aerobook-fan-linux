# aerobook-fan-linux

Fan control for the **Chuwi AeroBook Plus 15.6**, for Linux installations where the fan does not work as it should.

It is for this version of the laptop:

| | |
|---|---|
| Model | Chuwi AeroBook Plus 15.6" |
| CPU | Intel Core i5, 6th generation (i5-6287U) |
| Graphics | Intel Iris Graphics 550 |
| Display | 4K (3840x2160) |
| Mainboard | SU156SWR100 |

## The problem

Under Linux the fan stays slow even when the CPU is hot, and no driver sees it: there is no fan in `sensors`, and `pwmconfig` or `fancontrol` find nothing to control. The fan is driven entirely by the embedded controller (EC), whose built-in curve is too low, and the ACPI fan devices in the BIOS are not connected to anything.

## The solution

The EC firmware does accept one command from the operating system: bit 0 of EC register `0x10` runs the fan at full speed. `aerobook-fan` is a small shell script, run as a systemd service, that:

- turns the fan to full speed when the CPU stays at 68 °C or more for 10 seconds;
- gives control back to the EC when it drops to 58 °C, after at least 30 seconds;
- sets the bit again after a suspend, since the EC clears it.

There are only two states, the EC's own curve and full speed: the firmware offers nothing in between. Neither the BIOS nor the EC firmware is modified.

How this was found is in [FIRMWARE-NOTES.md](FIRMWARE-NOTES.md).

## Is it for your laptop?

```
cat /sys/class/dmi/id/board_name /sys/class/dmi/id/bios_version
```

It should print `AeroBook Plus` and a version containing `SU156SWR100`. It was developed and is used daily on one machine: Core i5-6287U, BIOS `CW-BI-SU156SWR100-SA66B-001-I`, EC firmware `V01.0A.10`, Debian 13.

**Do not use it on other models.** The same register can do something completely different there. The installer refuses to go on if the model does not match, and the script exits without writing if the register holds an unexpected value.

## Installation

1. The kernel must allow writing to the EC. On Debian `ec_sys` is built into the kernel, so add this to `GRUB_CMDLINE_LINUX_DEFAULT` in `/etc/default/grub`:

   ```
   ec_sys.write_support=Y
   ```

   then run `sudo update-grub` and reboot. Where `ec_sys` is a module, the service tries to load it with writing enabled and this step should not be needed (not tested).

2. Install:

   ```
   git clone https://github.com/Morfryn/aerobook-fan-linux
   cd aerobook-fan-linux
   sudo sh install.sh
   ```

With Secure Boot on, kernel lockdown may block access to the EC.

## Checking and tuning

`journalctl -u aerobook-fan -f` shows every change. To choose other temperatures run `sudo systemctl edit aerobook-fan` and add, for example:

```
[Service]
Environment=ON_C=65
Environment=OFF_C=55
Environment=ON_DELAY_S=5
```

then `sudo systemctl restart aerobook-fan`. If you use `thermald`, note that here it starts slowing the CPU down at 70 °C, so it helps to keep `ON_C` below that.

## Uninstalling

```
sudo sh install.sh --uninstall
```

## In italiano

Per il Chuwi AeroBook Plus 15.6 con Intel Core i5 di sesta generazione (i5-6287U), grafica Intel Iris 550 e schermo 4K, nelle installazioni di Linux in cui la ventola non funziona come dovrebbe: resta lenta anche quando il processore scalda. Questo piccolo servizio la porta al massimo quando la CPU resta a 68 °C o più per 10 secondi, e la restituisce al controllo automatico quando scende a 58 °C. Non modifica né il BIOS né il firmware. Va usato **solo** su questo modello. Per installarlo: aggiungere `ec_sys.write_support=Y` alla riga del kernel in `/etc/default/grub`, eseguire `sudo update-grub`, riavviare e lanciare `sudo sh install.sh`.

## License and warranty

GPL-2.0, see [LICENSE](LICENSE). No warranty: it writes to the embedded controller, use it at your own risk. Not affiliated with Chuwi.

Written with the help of Claude (Anthropic).
