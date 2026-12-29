# Firmware notes

What was found while looking for a way to control the fan of the Chuwi AeroBook Plus 15.6 (SU156SWR100), with BIOS SA66B-001-I and EC firmware V01.0A.10 (2020/07/15). No firmware image is included here.

## Why the usual ways do not work

- The BIOS Setup has `FAN1 Device` and `FAN2 Device`, both disabled by default, so the ACPI fans `TFN1` and `TFN2` (INT3404) report status 0.
- Enabling them would not help. In the SA66B DSDT, `TFN1._FSL` writes to `PENV`, `PINV`, `PPSH`, `PPSL` and `PSTP`, which are plain variables in memory and not EC fields, and then calls `ECMD(0x1A)`, whose body is empty. `CFSP`, read by `_FST`, is declared external and never defined: with FAN1 enabled Linux logs `AE_NOT_FOUND` for it.
- The ACPI map of the EC has temperature, battery and UCSI fields, but none for the fan. Reading the whole ACPI window (0x00-0xFF) through 210 seconds of idle, load and cooling showed only temperature registers changing.

## What the EC does

The EC's ACPI window is its XRAM at 0x0400-0x04FF, so EC register 0x10 is XRAM 0x0410.

The fan routine (CPU address 0x80DC) runs only in S0:

- if bit 0 of register 0x10 is set, PWM = 0xF0;
- otherwise the duty is interpolated from the CPU temperature (PECI):

| CPU °C | 35 | 50 | 65 | 80 | 90 |
|---|---|---|---|---|---|
| Duty | 30 | 50 | 80 | 90 | 90 |

  A duty below 40 becomes 0, and 99 or more becomes 90.

Register 0x10 appears in only three places in the firmware: it is cleared on entering S0, and read and cleared by the fan routine. This is why it is safe to use on this EC firmware, and why it has to be set again after a resume.

Other addresses:

| XRAM | Meaning |
|---|---|
| 0x03B8 | CPU temperature, copied to EC register 0x70 |
| 0x0764 | fan speed in RPM, outside the ACPI window, so not readable this way |
| 0x07A0-0x07AB | points of the fan curve |
| 0x1808 | fan PWM |
| 0x1809 | keyboard backlight PWM |

Setting the bit and clearing it again was tried on the real machine: the fan goes to full speed and back.
