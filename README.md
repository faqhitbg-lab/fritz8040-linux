# Custom Linux 4.19 LTS for AVM FRITZ!Media 8040

Working custom **Linux 4.19.325 LTS** kernel and minimal **BusyBox** initramfs for the **AVM FRITZ!Media 8040** (`HWRevision = 123.1.0.0`, `ProductID = Fritz_Box_Davinci`, TI TMS320DM6444ZWT / ARM926EJ-S).

> **Note / Забележка:**  
> I have no prior knowledge of Linux kernel development or Python. Everything in this repository—hardware reverse engineering, register mapping, kernel patches, and the GitHub Actions build workflow—was researched, debugged, and built step by step with AI assistance.  
> *Нямам познания по Linux ядро или Python програмиране. Всичко в това хранилище — хардуерният анализ, намирането на регистрите, пачовете за ядрото и автоматизираното компилиране в GitHub Actions — е направено стъпка по стъпка с помощта на AI.*

---

## What Works Out of the Box (100% Tested on Real Hardware)

- **Bootloader Compatibility:** Packaged via `srec2bin` at load address `0x80800000` (`MACH_TYPE = 901`) with a custom MMU/cache-off ARM stub so the stock **AVM EVA 1.416** bootloader boots `mtd1` directly from flash without errors.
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

## How to Build or Download

1. **Download prebuilt image:** Go to the **Actions** tab (or **Releases** if published), open the latest successful workflow run, and download the **`fritz8040-linux419-flash`** artifact (contains the ready-to-flash `mtd1` binary).
2. **Build yourself:** Fork this repository, open the **Actions** tab, select **Build Linux 4.19 LTS Flash (Fritz!Media 8040)**, and click **Run workflow**.
3. **Flashing:** Flash the resulting `mtd1` image to partition `mtd1` (`0x02060000 – 0x04000000`) via EVA bootloader FTP (`MEDIA FLSH` / `PUT mtd1 mtd1`).

---

## Disclaimer

This project is shared for educational and hardware preservation purposes. Flashing custom firmware carries a risk of bricking your device—make sure you have a full flash backup (`mtd0`–`mtd5`) and UART serial access before flashing.
