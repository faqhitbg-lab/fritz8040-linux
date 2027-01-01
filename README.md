# Custom Linux 4.19 LTS for AVM FRITZ!Media 8040

Working custom **Linux 4.19.325 LTS** kernel and minimal **BusyBox** initramfs for the **AVM FRITZ!Media 8040** (`HWRevision = 123.1.0.0`, `ProductID = Fritz_Box_Davinci`, TI TMS320DM6444ZWT / ARM926EJ-S).

> **Note / Забележка:**  
> I have no prior knowledge of Linux kernel development or Python. Everything in this repository—hardware reverse engineering, register mapping, kernel patches, and the GitHub Actions build workflow—was researched, debugged, and built step by step with AI assistance after a great deal of time, stress, and mistakes.  
> *Нямам познания по Linux ядро или Python програмиране. Всичко в това хранилище — хардуерният анализ, намирането на регистрите, пачовете за ядрото и автоматизираното компилиране в GitHub Actions — е направено стъпка по стъпка с помощта на AI gemini след изключително много време нерви и грешки.*

---

## Working Workflow File / Работещ файл за компилиране

- **Working USB + Linux 4.19 Workflow:** `.github/workflows/Linux 4.19 LTS Flash+usbTEST.yml`

### How to Build It Yourself (GitHub Actions) / Как да го компилирате сами

1. **Fork** this repository to your own GitHub account (click **Fork** at the top right).
2. Open the **Actions** tab in your forked repository (if prompted, click **"I understand my workflows, go ahead and enable them"**).
3. On the left sidebar, select **`Linux 4.19 LTS Flash+usbTEST.yml`**.
4. Click the **Run workflow** dropdown button on the right, then click the green **Run workflow** button.
5. Wait ~5–7 minutes for the build to finish.
6. Open the completed run, scroll down to **Artifacts**, and download **`fritz8040-linux419-flash`** (extract the ZIP archive to get the **`mtd1`** image file).

---

## What Works Out of the Box (100% Tested on Real Hardware)

- **Bootloader Compatibility:** Packaged via OpenWrt `srec2bin` at load address `0x80800000` (`MACH_TYPE = 901`) with a custom MMU/cache-off ARM stub so the stock **AVM EVA 1.416** bootloader boots `mtd1` directly from flash without errors.
- **Onboard USB +5V Power & Front Panel LEDs:** Automatically initialized inside the kernel (`arch_initcall`) via the two onboard **SN74LV595A** shift registers (`GPIO37–40` after clearing SPI bit `0x100` in `PINMUX1`):
  - **USB Host +5V (4.95V):** Enabled automatically (`chip1 = 0x02`, controls `MP2364DF` Channel A) — USB flash drives work directly without an external powered hub.
  - **Front Panel LED:** Yellow Power LED enabled (`chip0 = 0x01`).
- **USB Mass Storage:** All 12 USB/SCSI/FAT32 `.ko` modules are built and loaded automatically at boot, detecting USB flash drives (`/dev/sda1`) and mounting to `/mnt`.
- **Ethernet (100Mbps Full Duplex):** TI DaVinci EMAC + Infineon ADM7001 PHY configured at `192.168.178.1` (`MAC 00:1F:3F:A1:B0:48`).
- **Network Services:**
  - **Telnet:** Active on port `23` (`telnet 192.168.178.1`).
  - **Anonymous FTP:** Active on port `21` with write access to `/tmp`.
- **Serial Console (UART0):** Clean shell output at `115200 bps` (8N1, no flow control).

---

## AVM EVA 1.416 Bootloader Specifics / Особености на EVA 1.416

- **Image Format & Load Address:** EVA 1.416 expects a raw executable image packaged in AVM/ADAM2 `srec2bin` format linked at RAM load address **`0x80800000`** (partition `mtd1` at flash `0x02060000 – 0x04000000`). Standard `uImage` files or unstripped/oversized kernels will be rejected or crash during decompression.
- **CPU State on Hand-off:** EVA jumps to `0x80800000` with caches/MMU in bootloader state and does not pass standard ATAGs (`Machine ID = 901` for `DaVinci DM644x EVM` must be set explicitly in the pre-boot stub).
- **Clocking:** The board uses a `27.000 MHz` crystal with a TI `CDCE949` PLL (`SYSCLK = 162 MHz`, CPU `297 MHz`), requiring `81000000` timer patching in `dm644x.c` and `console=ttyS0,345600n8` so UART0 outputs at exact `115200 bps`.
- **Peripherals in EVA:** EVA does **not** enable the USB VBUS power rail or the `SN74LV595A` shift registers—they remain off until initialized by the Linux kernel.

---

## Flashing Method (100% Working) / Метод за качване (100% работещ)

> **Important:** Connect your PC directly to the FRITZ!Media 8040 Ethernet port with a static PC IP **`192.168.178.10`** (subnet `255.255.255.0`) and connect a USB-to-TTL serial adapter (`3.3V`) to UART0.

1. **Stop EVA 1.416 in PuTTY (`115200 bps`, 8N1, Flow control: None):**
   - Power on the board and watch PuTTY.
   - As soon as the prompt **`Eva_AVM >`** appears, immediately press **any letter key followed by `Enter`** to interrupt auto-boot and keep EVA in bootloader mode.

2. **Upload `mtd1` from your PC (`192.168.178.10`) using `ncftp`:**
   Open a terminal/command prompt in the folder containing the `mtd1` file and run:
   ```text
   ncftp -u adam2 -p adam2 192.168.178.1
   binary
   quote MEDIA FLSH
   put mtd1
   quit
   ```

3. **Reboot:**
   - Wait until the progress dots (`......`) finish writing to flash and `put mtd1` completes.
   - Power-cycle (unplug and plug back in) the FRITZ!Media 8040 **without pressing anything in PuTTY**—Linux 4.19 will boot automatically.

---

## Hardware Reference Map (FRITZ!Media 8040)

| Component | Details |
| :--- | :--- |
| **SoC** | TI TMS320DM6444ZWT (ARM926EJ-S @ 297 MHz, SYSCLK 162 MHz, TI CDCE949 PLL) |
| **RAM / Flash** | 64 MB DDR2 (`0x80000000`) / 32 MB Spansion MirrorBit NOR Flash (`0x02000000`) |
| **Power Rails** | `MP2364DF` (3.3V system + switchable +5V USB), `MP2305DS` (1.2V core), `84AC/N12A` (1.8V RAM) |
| **Shift Registers** | 2x `SN74LV595A` controlled via `GPIO37` (SRCLK0), `GPIO38` (SRCLK1), `GPIO39` (RCLK), `GPIO40` (SER) |
| **Ethernet PHY** | Infineon ADM7001 (`davinci_mdio-0:01`) |
| **Audio DAC** | AKM AK4353VF (24-bit Stereo DAC) |

### `SN74LV595A` Bit Mapping

- **`chip0` (Front Panel LEDs, active high):**
  - `0x01` — Power (Yellow)
  - `0x02` — Power/Error (Red)
  - `0x04` — WLAN (Yellow)
  - `0x08` — PLAY (Yellow)
  - `0x10` — INTERNET (Yellow)
  - `0x20` — INFO (Yellow)
- **`chip1` (Board Power & Peripherals):**
  - `0x01` — LAN PHY Reset (`0` = normal operation, `1` = PHY reset / link down)
  - `0x02` — USB `+5V` Enable (`1` = 4.95V ON, `0` = OFF)

---

## Disclaimer

This project is shared for educational and hardware preservation purposes. Flashing custom firmware carries a risk of bricking your device—make sure you have a full flash backup (`mtd0`–`mtd5`) and UART serial access before flashing.
