# Radxa Zero 3W

The board (RK3566, 2 GB): its ports, header, kernel and the OS image this repo builds for it,
and what on it does or does not work as documented. **rampod** is the name of the board
support (`build-rockchip.sh` and the `rampod` base overlay; Seth, 2026-10-21, to keep it
distinct from the Pi Zero 2 W campods). A role is board plus payload, as campod and coordinator
are, because the camera is baked into the image and one image runs one stack. The FLIR unit's
role is **blackfly** (`roles/blackfly.env`, `DATA_MOUNT=/var/lib/blackfly`); how that pod is
put together is in coordinator's
[docs/blackfly.md](https://github.com/symmatree/coordinator/blob/main/docs/blackfly.md), and
the camera in
[docs/rekon10/flir-blackfly-s.md](https://github.com/symmatree/coordinator/blob/main/docs/rekon10/flir-blackfly-s.md).
blackfly also carries a B0310 (IMX708) on the CSI ribbon, `rampod-imx708` in `roles/blackfly.env`,
as the bench unit for a Radxa campod; a Radxa campod would be its own role.
Written first on 2026-10-21 as a plan before any board arrived; facts measured on blackfly
since then say so.

Every fact is labelled. **Read** means a source was opened and the line is cited.
**Measured** means bytes were parsed: the published Armbian images were downloaded,
checksum-verified and inspected offline, and nothing from them was executed. **Inferred** is
reasoning. **Open** is a question nobody has answered yet. Treat the labels as the content.

## The shape, in one paragraph

Take the published Armbian trixie minimal image on the **vendor** kernel (Rockchip's 6.1 BSP)
and convert it the way `build-image.sh` converts Raspberry Pi OS. Keep the vendor's loader
bytes. Re-lay the root into the same btrfs subvolume graph. Put `/boot` on a FAT partition so
the flash-time cloud-init seed works unchanged. Then converge with the same playbooks, behind
a hardware knob. The requirements are the gadget network, PPS and the camera; the rest is
settled as it comes up. A rampod has one ADXL345, on CS0.

## Kernel: vendor

Seth, 2026-10-21: the vendor kernel, at least until it causes a problem. The reason is the
cameras. Measured from the two published images' `/boot/config-*`:

| | vendor 6.1.172 | current (mainline) 6.18.44 |
|---|---|---|
| `VIDEO_ROCKCHIP_CIF` (MIPI capture) | y | absent |
| `VIDEO_ROCKCHIP_ISP` (Rockchip ISP) | y | absent |
| `VIDEO_IMX708` | y | absent |
| `VIDEO_IMX219`, `VIDEO_OV5647` | y, y | m, m |
| `USB_VIDEO_CLASS` (UVC) | y | m |

Mainline has sensor drivers but no capture or ISP driver for this chip, so no MIPI module
works on it. The vendor kernel has both, and the board's camera pipeline is in its device tree
(below). It also avoids the mainline-only half of the USB3 defect described under the USB3 port.
The cost: it is Rockchip's 6.1 tree, so its device-tree node names and spidev compatible
(`rockchip,spidev`) are vendor-shaped, and upstream fixes reach it later (inferred).

The other things this layer depends on are built in vendor 6.1.172 (measured):

| option | vendor 6.1.172 |
|---|---|
| `BTRFS_FS` | m |
| `PPS_CLIENT_GPIO` | m |
| `USB_DWC3`, `_DUAL_ROLE` | y, y |
| `USB_ETH` (g_ether) | m |
| `USB_CONFIGFS_ECM` / `_NCM` | y / y |
| `USB_XHCI_HCD` | y |
| `SPI_ROCKCHIP` / `SPI_SPIDEV` | y / y |
| `PSI` (`PSI_DEFAULT_DISABLED` unset) | y |
| `DW_WATCHDOG` | y |
| `CMA_SIZE_MBYTES` | 16 (`armbianEnv.txt` passes `cma=256M`) |

**IMX708 is built in.** Read: the driver (`drivers/media/i2c/imx708.c`, plus the `dw9807`
focus-motor regulator) was merged into Armbian's vendor branch `rk-6.1-rkr5.1` on 2026-03-25
([armbian/linux-rockchip#457](https://github.com/armbian/linux-rockchip/pull/457)). Measured,
26.11.3: `CONFIG_VIDEO_IMX708=y` and `CONFIG_REGULATOR_DW9807=y`, and `modules.builtin` lists
both. The build checks `modules.builtin` for it.

## What the hardware gives us

**Two USB-C ports, one per job.** Read: Radxa's hardware doc
([hardware-interface.md:107](https://github.com/radxa-docs/docs/blob/main/i18n/en/docusaurus-plugin-content-docs/current/zero/zero3/hardware-design/hardware-interface.md))
says "USB-C 1 (USB 2.0 OTG, supports power and OTG) and USB-C 2 (USB 3.0 HOST). The board is
powered via the USB-C 1 port." So one lead to the coordinator's hub carries power and the
gadget link, as on the Zero 2 W.

**Both controllers are DWC3, and the OTG one is high-speed only.** Measured, the vendor
image's `rk3566-radxa-zero3.dtb`:

| node | `dr_mode` | PHYs | other |
|---|---|---|---|
| `/usbdrd/usb@fcc00000` | `otg` | `usb2-phy` | `maximum-speed = "high-speed"`, `extcon` set |
| `/usbhost/usb@fd000000` | `host` | `usb2-phy`, `usb3-phy` | |

Mainline's tree agrees (read, `rk356x-base.dtsi:265-291`, `rk3566-base.dtsi:26-31`). That
corrects `coordinator/docs/os-and-driver-handoff.md`, which says the OTG port is dwc2-family.
The gadget link stays at 480 Mbit/s, the class the Zero 2 W already runs at. Read, the
[v1.11 schematic](https://dl2.radxa.com/zero3/docs/hw/3w/radxa_zero_3w_v1110_schematic.pdf) (dl2.radxa.com serves it; dl.radxa.com refuses connections), sheets 17 and 22: the power
Type-C (J2) is `USB_OTG0` and the USB3 Type-C (J9) is `USB3_HOST1`. Header pins 2/4 and J2's
VBUS are the same `+5V_INPUT` net, which feeds `VCC_SYS` (sheets 20, 22).

**The header keeps the Pi's physical pins.** Read: mainline `gpio-line-names`
(`rk3566-radxa-zero-3.dtsi:108-177`) and Radxa's pinout agree.

| function | Pi Zero 2 W today | Zero 3W | same physical pin |
|---|---|---|---|
| serial (loader only, see step 6) | 8 / 10 | 8 / 10, UART2_M0, 1500000 baud | yes |
| SPI MOSI / MISO / SCLK | 19 / 21 / 23 | 19 / 21 / 23, SPI3_M1 | yes |
| SPI CS0 (the ADXL345) | 24 | 24, SPI3_CS0_M1 | yes |
| SPI CS1 | 26 | **26 is not connected** | **no** |
| PPS | 37, GPIO26 | 37, `GPIO1_A4` | yes |

A rampod carries one ADXL345 (Seth, 2026-10-21), on CS0, so the missing CS1 is not used.

**Camera connector.** Read, the same Radxa doc: "one 4-lane MIPI CSI interface with a 22-Pin,
0.5mm pitch FPC connector", with the camera's I2C on `I2C2_M1`. The Arducam / Pi Camera
modules have the 15-pin connector, so they need a 15-to-22-pin cable of the kind sold for the
Pi Zero. That the pinout is Pi-compatible comes only from a camera vendor's wiki seen through a
search summary, not from Radxa (unverified).

**Watchdog:** `watchdog@fe600000`, `snps,dw-wdt`, no `status` property in the vendor dtb, so
it is enabled (measured). **RTC:** the RK817 PMIC registers an `rk808-rtc` (read). The pods
have no DS3234.

## The MIPI cameras

Measured, the vendor dtb: the camera pipeline is present and disabled, for an overlay to turn
on -- `mipi-csi2`, `csi2-dphy0..2`, `rkcif@fdfe0000` with `rkcif_mipi_lvds`, and
`rkisp@fdff0000` with `rkisp-vir0/1`.

Measured, the vendor image's overlays: `radxa-zero3-rpi-camera-v1.3` (OV5647) and
`radxa-zero3-rpi-camera-v2` (IMX219) ship for this board. There is none for IMX708 on this
board; `recomputer-rk3576-devkit-cam0-rpi-v3` and the rk3588 equivalents ("Raspberry Pi Camera
v3 (IMX708) pipeline") ship for other Rockchip boards. Ours is `roles/blackfly/rampod-imx708.dtso`:
the zero3 IMX219 overlay with the sensor node swapped. Measured, CI: it applies to the 26.11.3
board dtb and the sensor node reads `compatible = sony,imx708`. Open: whether the sensor
probes on the board.

Read, a [Radxa forum thread](https://forum.radxa.com/t/imx290-imx519-imx708-imx477-on-zero-3w/31353),
Aug-Sep 2026, on a Zero 3W:

- IMX708 at 1920x1080 / 60 fps and 1536x864 / 120 fps; "max window size of 4080x2568".
- Autofocus is reported both working and missing in the same post.
- IMX519 and IMX477 also reported working; IMX290 working after a cable change.
- Image quality comes from Rockchip's ISP tuning (`rkaiq` IQ files, one per sensor); the
  poster's were made for the Rock 5B/5C.

Inferred: none of this is libcamera, which the campod's `campod-capture` is built on, so the
capture code does not carry over as is. The replacement is flight-platform's.

## The USB3 port (J9)

**Power.** Read, schematic sheet 17: J9's 5 V comes from `VCC_SYS` through an **SY6280AAC**
load switch with its enable pulled high, so it is always on, and a 4.7 kOhm set resistor. The
[datasheet](https://olimex.com/Products/Components/IC/SY6280/resources/SY6280AAC.PDF) gives
`Ilim = 6800 / Rset`, so about **1.45 A** nominal; at its +/-25 % on the 1 A point, roughly
1.1-1.8 A. The "500 mA" in Radxa's
[product brief](https://dl2.radxa.com/zero3/docs/hw/3w/radxa_zero_3w_product_brief.pdf) is the
USB 3.0 specification figure, not this setting. A
[forum user](https://forum.radxa.com/t/radxa-zero-3e-increase-500ma-for-usb3/26956) reported
being unable to raise a 500 mA limit; that thread was not re-read against the schematic.
Whatever a device draws from J9 comes off `VCC_SYS`, so off the same `+5V_INPUT` as the board
and through whatever feeds J2 (sheets 20, 22).

**The USB3 port has a reported kernel defect.** Read,
[Armbian forum, Aug-Nov 2025](https://forum.armbian.com/topic/54531-usb3-port-issues-on-radxa-zero-3-armbian-vs-vendor-builds-usb-hub-fails-upside-down-speed-bug/):

- Type-C plug orientation decides whether the link enumerates at 480M or 5000M, on every
  kernel branch, vendor included.
- An unpowered hub fails on mainline 6.12/6.16 and works on vendor 6.1.

**Why orientation matters: a lane mux nobody drives.** Read, schematic sheet 17 (flight-hardware's
reading, and the part and net names confirmed in the PDF's text): J9's SuperSpeed pairs go
through a CH482D 2:1 mux (U12) whose `SEL` comes from the GPIO net `USB3.0_EN_H` through an
N-FET (Q4, 2SK3018) with a 10k pull-up. Orientation is detected by an ET7301B CC controller (U6)
on `I2C3_M1` with interrupt `TYPEC_INT`; it does not drive `SEL` itself.

Read by flight-hardware from the rendered sheet: `SEL` (U12 pin 8) has a 10k pull-up (R71) to
`VCC_3V3` and is pulled to ground by Q4, whose gate is driven from `USB3.0_EN_H` through 1k.
So `USB3.0_EN_H` high gives `SEL=0` (SW1; "SEL (0=SW1,1=SW2)" is printed on the sheet), and
low or undriven gives `SEL=1` (SW2). The mux enable is tied to ground, so it is always on.
U6's CC pins go to J9, its `INT#` to `TYPEC_INT` with a 2.2k pull-up, and nothing of it to
`SEL`.

- Read, Armbian vendor tree `rk-6.1-rkr5.1`, `rk3566-radxa-zero3.dtsi:609-621`: an
  `fcs,fusb302` node at `0x22` on i2c3, interrupt `GPIO3_C7`, and
  `sel-gpios = <&gpio0 RK_PC5 GPIO_ACTIVE_HIGH>`. Measured: the same in the image's dtb.
- Read, that tree's `drivers/usb/typec/tcpm/fusb302.c`: the only GPIO it requests is
  `fcs,int_n` (line 1643). Nothing reads `sel-gpios`.
- Measured: the mainline (`current`) dtb has no node on that controller at all.

Inferred: `GPIO0_C5` is `USB3.0_EN_H` (from the dtsi's `sel-gpios`; the schematic's text
extraction does not give the ball). On both kernels nothing sets it from the detected
orientation, so `SEL` stays at 1 (SW2) unless the pin comes out of reset driven high, and only
one plug orientation gets SuperSpeed -- which is the forum's symptom. The other way out would
be driving `GPIO0_C5` from the polarity the CC controller reports (a kernel or userspace hook).
`lsusb -t` names the speed: `5000M` is SuperSpeed, `480M` is not.

Measured on blackfly, 2026-10-27, with a USB3 camera on J9 through a USB-C splitter cable:
`/sys/class/typec/port0` (the fusb302 at `3-0022`) read `orientation: unknown` with no
`port0-partner`, and the camera enumerated at `480M` in both plug orientations.

**usbfs.** The default `usbcore.usbfs_memory_mb` is 16 (read, `drivers/usb/core/devio.c`), a
cap on usbfs transfer memory, not a reservation. `roles/blackfly.env` raises it to 1000 in
`extraargs` for the FLIR on blackfly
([docs/blackfly.md](https://github.com/symmatree/coordinator/blob/main/docs/blackfly.md)).

## The OS image

**Base: Armbian 26.11.3, trixie, minimal, vendor kernel 6.1.172-vendor-rk35xx** (measured:
`/etc/armbian-release` `VERSION=26.11.3`, `BOARD=radxa-zero3`; the kernel dated 2026-11-24).
Armbian's archive keeps only the current release. It boots mainline U-Boot 2025.10 (measured,
the loader's version string, built 2026-11-13), as the `current` image
does, because the board config switches every branch to it. The device tree is
`rockchip/rk3566-radxa-zero3.dtb` (measured, `fdtfile=` in `armbianEnv.txt`).

**WiFi:** AIC8800 over SDIO. The `radxa-aic8800` extension installs Radxa's
`aic8800-sdio-dkms` 5.0+git20260123, and the image carries modules built for its kernel
(measured). Inferred: with the kernel frozen in the image, DKMS is a build-time compile rather
than a moving part on the device.

The driver defaults to `custregd=1`, which registers the radio as self-managed with the
driver's own permissive `00` table and ignores the kernel's regulatory domain. Measured on
blackfly: `phy#0 (self-managed) country 00` (2380-2520 and 5140-5980 MHz, 20 dBm, no DFS)
while the global domain read US. The image sets `options aic8800_fdrv custregd=0`, the
driver's documented switch to the kernel's database, so `wifi-country` applies.

### What the conversion has to do

The Pi conversion is `build-image.sh` plus `assemble-btrfs.sh`. Measured: the Armbian image is
GPT with one ext4 partition (`rootfs`) at sector 32768, `/boot` a directory on it, and the
loader in the gap before it (idbloader `RKNS` at sector 64, U-Boot FIT at 16384). Measured: the
stock U-Boot contains `fatload` and `ext4load` and the string `btrfs` zero times.

1. **Copy sectors 64 through 32767 verbatim, then write GPT.** `parted mklabel msdos` and the
   fixed MBR id do not carry over. GPT partition GUIDs can be set explicitly, which keeps
   PARTUUIDs identical across cards (inferred, `sgdisk --partition-guid`).
2. **p1: FAT `/boot`, holding `boot.scr`, `armbianEnv.txt`, kernel, initrd, dtbs, overlays and
   the cloud-init seed.** U-Boot can read it (measured). Armbian supports FAT `/boot` itself:
   its kernel package copies instead of symlinking when `/boot` is vfat (read,
   `lib/functions/compilation/kernel-debs.sh:165-180`), and its cloud-init extension forces
   `BOOTFS_TYPE=fat` and reads NoCloud from that partition (read,
   `extensions/cloud-init/cloud-init.sh`). The conversion copies `/boot` with symlinks
   dereferenced. Armbian sizes FAT `/boot` at 512 MiB for two kernel branches (read,
   `partitioning.sh:93-98`).
3. **p2: btrfs, `assemble-btrfs.sh` unchanged.** The initramfs needs btrfs, which is a module
   (measured). `armbianEnv.txt` takes `rootdev=PARTUUID=...`, `rootfstype=btrfs`, and
   `rootflags=subvol=@` via `extraargs` (measured, the image's `boot.cmd:40`).
4. **Device tree, through `armbianEnv.txt`.** Measured, the image's `boot.cmd:50-62`:
   `overlays=` loads `dtb/rockchip/overlay/<prefix>-<name>.dtbo` and falls back to
   `<name>.dtbo`; `user_overlays=` loads `overlay-user/<name>.dtbo`. So:
   - **SPI:** the shipped `rk3568-spi3-m1-cs0-spidev` (measured: its metadata lists
     `radxa,zero3`, pins `GPIO4_C2`/`C3`/`C5`/`C6`, and a `rockchip,spidev` node on CS0).
   - **Camera:** a per-unit overlay. The shipped `radxa-zero3-rpi-camera-v2` /
     `-v1.3` for IMX219 / OV5647; our own for IMX708.
   - **Our own `.dtso`** in `user_overlays=`: `pps-gpio` on `GPIO1_A4` with the falling edge,
     `dr_mode = "peripheral"` on `usb@fcc00000`, `fiq-debugger` disabled (step 6), and
   `gmac1` disabled: the 3W has no Ethernet, and with it enabled `end1` logs `Failed to
   reset the dma` on every bring-up attempt (measured on blackfly). Also `gpu` disabled (the
   kernel's Mali driver is built for CSF GPUs and fails to probe the G52).

   **SD clock.** Measured on blackfly: at 148.5 MHz SDR104 tuning failed with `All phases
   bad!` and the card fell back to 50 MHz high speed (the same failure on this slot is in
   [DietPi#8083](https://github.com/MichaIng/DietPi/issues/8083), card-dependent there). The
   card clock is half of `clk_sdmmc0`, whose parents are `xin24m`, `gpll_400m`,
   `gpll_300m`, `cpll_100m`, `cpll_50m` and `clk_osc0_div_750k`, so the reachable card
   clocks are about 200, 148.5 and 50 MHz. A 100 MHz `max-frequency` was tried: it gave
   SDR104 timing at a 50 MHz card clock, no faster than the fallback, so the base dtb's 150
   MHz stands. Inferred: the vendor dtb's `otg` with
     `extcon` would leave the role to cable detection, and the Pi campods pin it to
     peripheral.
5. **Kernel command line,** via `extraargs`: root, and `cma=256M` kept. No `psi=1`: PSI is on
   by default (measured).
6. **No Linux serial console, to start** (Seth, 2026-10-21: no console rather than one
   half-shared). Measured: `boot.cmd` sets `console=ttyS2,1500000` (line 29) while the dtb
   has `fiq-debugger` enabled (`rockchip,serial-id = 2`, 1500000 baud) and `serial@fe660000`
   (UART2 itself) disabled, so two drivers lay claim to pins 8/10. The conversion sets
   `console=display` in `armbianEnv.txt`, which drops the serial `console=` token, and our `.dtso` sets `fiq-debugger` to disabled, so no
   kernel driver owns UART2. Inferred, not measured: the loader (TPL/SPL/U-Boot, copied
   verbatim in step 1) still prints on UART2 at 1500000 before Linux starts. A Linux console
   later is either UART2 alone (`fiq-debugger` off, `serial@fe660000` on, `ttyS2`) or a
   different UART on other header pins.
7. **cloud-init:** install it, since the image has none (measured), and disable
   `armbian-firstrun` the way the extension does. Open: whether `Flash-Card.ps1`'s rpi-imager
   path writes the seed onto a non-Pi image's FAT partition, or whether this role needs its own
   seed writer.
8. **Remove what an appliance should not run.** Measured enabled on the vendor image:
   - `armbian-ramlog` (`/var/log` on a RAM disk) and `armbian-zram-config`;
   - `armbian-hardware-monitor`, `-optimize`, `-led-state` and `-resize-filesystem`;
   - timers `apt-daily`, `apt-daily-upgrade`, `man-db`, `fstrim`, `logrotate`,
     `dpkg-db-backup`, `e2scrub_all` and `fake-hwclock-save`;
   - cron jobs `armbian-updates`, `armbian-truncate-logs` and `armbian-check-battery`;
   - the motd scripts (measured on the `current` image).
9. **Credentials and host keys.** Measured: root has a password (`1234` on the `current`
   image; the vendor image's hash is present and was not cracked), sshd has
   `PermitRootLogin yes`, and the image ships six pre-generated SSH host key files, which
   `armbian-firstrun` regenerates. **Disabling firstrun without regenerating host keys some
   other way gives every card the same host key.** The conversion locks root, turns root SSH
   off, deletes the host keys, and generates them on first boot.
10. **Networking:** the image is netplan (`10-dhcp-all-interfaces.yaml`) + systemd-networkd,
   with no NetworkManager (measured). The gadget profile, the WiFi keyfile and pod-link's radio
   control (`WirelessEnabled` over D-Bus, `docs/pod-bus.md`) all assume NetworkManager.
   Inferred: the conversion installs NetworkManager and removes netplan, so the network layer
   matches the Pi roles rather than gaining a second implementation.
11. **Packages:** the same `APT_INSTALL` as the campod role. `btrfs-progs` is already present
    (measured). This role has no `raspi-config` cascade to guard, but the purge simulation
    carries over as is.
12. **IMX708:** built into the kernel; the build checks `modules.builtin`.

### What carries over, and what does not

Carries over: `assemble-btrfs.sh`, `grow-rootfs.sh`, the `/etc/fleet-image` manifest, the
purge-simulate and mark-manual guards, the timer masks, swap off, and passwordless sudo. Of the
21 claim checks, the subvolume, mount, manifest, purge, timer, swap, sudo and grow checks apply
unchanged. The `config.txt`, `cmdline.txt`, `gpu-split` and `/boot/firmware` checks need
Rockchip equivalents: an `armbianEnv.txt`-in-force check, an overlay-applied check against
`/proc/device-tree`, and the UDC check pointed at `fcc00000.usb`.

Does not apply: `gpu_mem`, the CMA arithmetic for picamera2 buffers, the module blacklist's
contents, and tryboot. Inferred: U-Boot gives this board real slot selection, so coordinator#372
is easier here than on the Zero 2 W, not harder.

In the converge (coordinator `host/ansible`), the Pi-shaped parts are in `campod-hardware`,
`bootstrap`, `power-resilience` and the chrony PPS units. rampod is its own role name, but the
gadget network, MAC derivation, chrony client and payload plumbing stay shared code, with the
board difference as a knob rather than a copy. Read: the MAC derivation hashes the hostname
(`provision/README.md`), so it does not depend on the `campod-` prefix.

## Sequence

**Now, with no board (de-risking):**

1. Add `roles/rampod.env` and a Rockchip branch of `build-image.sh` that does steps 1-12,
   and build it in CI on `ubuntu-24.04-arm` next to the Pi roles. Everything up to booting is
   checkable offline: GPT, loader bytes, btrfs in the initramfs, `armbianEnv.txt`, the IMX708
   module present, the overlays applying with `fdtoverlay` against `rk3566-radxa-zero3.dtb`.
2. Write the `.dtso` and the IMX708 overlay, and test them with `fdtoverlay` plus `dtc -I dtb`
   read-back.
3. Extend `probe-claims.py` / `check-claims.py` with the Rockchip checks above.

**When a board arrives,** in the order of the requirements:

1. Boot the stock Armbian vendor image once, with a UART on pins 8/10 at 1500000 baud, and
   record what the loader and kernel print there, `lsusb -t`, `dmesg` and `/proc/meminfo` as a
   baseline before any of our changes.
2. Boot our image. Check that cloud-init personalises it and the claim checker passes.
3. Bring the gadget link up against the coordinator.
4. PPS on pin 37, then the ADXL345 on CS0.
5. Camera: a MIPI module on its overlay (`media-ctl -p`, a raw frame through `rkcif`); the
   FLIR on a bench supply (`lsusb -t` speed in both plug orientations, then `arv-camera-test`
   or SpinView for throughput).
6. Converge with the board knob.

## Decisions that are not this layer's

- **The FLIR's power and capture software:** in coordinator's
  [docs/blackfly.md](https://github.com/symmatree/coordinator/blob/main/docs/blackfly.md).
- **USB3 orientation** (drive the mux select, or fix the plug orientation): open.
- **Capture software for the MIPI modules** (the Rockchip ISP path), and pixel format and
  compression, which set the write rate: flight-platform.
- **Which MIPI modules the later rampods carry:** Seth, by trying them. Each one is a sensor
  driver that the vendor kernel builds or not (the table above) plus an overlay.
- **rampod hostnames and bus topics:** the name is settled; the hostname scheme and topic
  names are not written down yet.
