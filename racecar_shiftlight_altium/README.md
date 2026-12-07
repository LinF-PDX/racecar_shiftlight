# Shift-light electrical design

The **Rev 1.0 display PCB** carries fourteen WS2812B RGB LEDs and a single-digit seven-segment gear display. It has no microcontroller of its own: a TI F28379D LaunchPad sends it logic-level control signals and supplies its 5 V power.

Files: [Altium project](racecar_shiftlight.PrjPcb) · [Schematic PDF](racecar_shiftlight_schematic_pdf.pdf) · [Firmware documentation](../src/README.md)

![Hand-assembled shift-light PCB above an unpopulated board](../media/images/pcb_actual.png)

*Rev 1.0 hardware. The hand-assembled display board is shown above a bare PCB.*

## Electrical architecture

```mermaid
flowchart LR
    OUTLET["Car 12 V outlet<br/>+ USB adapter"] -->|"USB 5 V"| MCU["TI F28379D LaunchPad"]
    CAN["Vehicle CAN"] --> MCU
    MCU -->|"J1.1 · 5V"| RAIL["Display PCB 5 V rail"]
    MCU -->|"J1.2 · DIN"| R1["R1 · 330 Ω series"] --> RGB["U1–U14 · WS2812B chain"]
    MCU -->|"J2.1–J2.4 · gear bits"| BCD["U18/U19 · low-side switches"]
    MCU -->|"J1.3 · brightness PWM"| BLANK["U17 · low-side switch"]
    BCD -->|"D0–D3"| DEC["U16 · BCD decoder"]
    BLANK -->|"BL_n"| DEC
    DEC -->|"R8–R14 · 330 Ω each"| DIGIT["U15 · seven-segment display"]
    RAIL --> RGB
    RAIL --> DEC
```

The car's CAN bus connects to the LaunchPad's CAN pins, so this board only handles logic-level signals and power.

## Power

The whole system runs from the car's 12 V accessory outlet:

1. A 12 V-to-USB adapter in the outlet powers the LaunchPad through its USB port.
2. The LaunchPad's 5 V rail connects to `J1.1` (`5V`) on the display PCB, and `J1.4` (`GND`) is the shared ground.
3. On the display PCB, the `5V` rail feeds the RGB LEDs, the BCD decoder, the logic pull-ups and the power indicator.

<!-- TODO: note where the LaunchPad taps the car's CAN bus (e.g. OBD-II pins 6 and 14). -->

The power indicator is the LED `D1` with its 330 Ω series resistor `R6`. The schematic estimates about **9 mA** in this branch, using a 2 V LED forward drop (schematic page 2).

**Current budget.** At full white, the 14 pixels could draw roughly 0.5 A (the WS2812B-V5 datasheet rates each color channel at 12 mA) to 0.85 A (older parts at about 20 mA per channel). That is at or beyond what a standard 500 mA USB port supplies. The firmware never sends that: day colors use one channel at 26–30 of 255 and night colors use 2 of 255 (see [LED patterns](../src/README.md#from-engine-rpm-to-ws2812b-pwm)). The LEDs therefore draw only tens of mA. The seven-segment display adds roughly 60 mA peak with all segments lit, so the board's estimated peak draw is around 150 mA.

## Connector pinout

`J1` and `J2` are four-position TE Connectivity `284414-4` screw terminal blocks with 3.5 mm pitch (schematic page 3). The LaunchPad connection column uses the firmware's pin mapping.

| Pin | PCB signal | LaunchPad connection |
| --- | --- | --- |
| J1.1 | `5V` | LaunchPad 5 V rail |
| J1.2 | `DIN` | GPIO15 (`ePWM8B`), serial data for the RGB chain |
| J1.3 | `7_SEG_BRIGHTNESS_PWM` | GPIO130, display blanking PWM |
| J1.4 | `GND` | LaunchPad ground |
| J2.1 | `D0_IN` | GPIO125, least significant gear bit |
| J2.2 | `D1_IN` | GPIO124 |
| J2.3 | `D2_IN` | GPIO59 |
| J2.4 | `D3_IN` | GPIO58, most significant gear bit |

## WS2812B shift light

`DIN` passes through **R1 (330 Ω)** to the first pixel, `U1`. Each pixel takes its own 24-bit color word from the incoming stream and forwards the rest to the next pixel. The `DOUT_U7` net carries the data across the gap left for the seven-segment display to `U8`. `U14` is the final pixel (schematic page 1).

Each pixel has a **100 nF** bypass capacitor across its supply (`C2`–`C15`), and `C1` adds **1 µF** at the first pixel. The firmware generates the WS2812B bitstream with ePWM8 and DMA. Color and brightness for both day and night modes are encoded in that data stream (see [Firmware PWM architecture](../src/README.md#from-engine-rpm-to-ws2812b-pwm)).

## Seven-segment gear display

### Gear bits and segment drive

The LaunchPad's GPIOs are 3.3 V, but the CD74HC4511 decoder runs at 5 V and needs about 3.5 V to see a logic high. `U18` and `U19` (dual `SZNUD3124DMT1G` low-side switches) translate the four gear bits to 5 V logic (schematic pages 2–3):

- When an MCU signal is high, its switch pulls the corresponding decoder input to ground.
- When the switch is off, a **10 kΩ** pull-up (`R2`–`R5`) raises the decoder input to 5 V.

The decoder therefore receives an **inverted** copy of the four MCU signals. The firmware sends the inverted code so that the decoder sees normal BCD.

| Firmware output | MCU pins `D3_IN`–`D0_IN` | Decoder pins `D3`–`D0` | Display |
| --- | --- | --- | --- |
| Third gear | `1100` | `0011` | `3` |
| Startup check | `0111` | `1000` | `8` |
| No gear selected | `0000` | `1111` | Blank |

`U16` (`CD74HC4511M96`) decodes the BCD inputs and sources current into the seven segments of `U15` (`SC56-11SURKWA`). `R8`–`R14` are **330 Ω** series resistors, one per segment. Both display cathodes connect to ground, and the decimal-point pin is left open. The decoder's latch enable is tied low for continuous decoding, and its lamp-test input is tied high. `C16` (1 µF) and `C17` (100 nF) bypass the decoder supply (schematic page 2).

### Brightness control

One channel of `U17`, another low-side switch, pulls the decoder's active-low blanking input, `BL_n`, to ground when GPIO130 is high. `R7` (10 kΩ) pulls `BL_n` back to 5 V when the switch is off. The display is therefore lit during the **low** portion of the LaunchPad's 100 Hz PWM cycle (schematic pages 2–3; see [Firmware brightness settings](../src/README.md#drive-the-seven-segment-display)).

| Mode | GPIO130 high time | Display lit |
| --- | --- | --- |
| Day | 40% (4 ms) | 60% (6 ms) |
| Night | 90% (9 ms) | 10% (1 ms) |

## PCB layout

The board is **127 × 25.4 mm** with top and bottom copper layers. The top side holds the RGB LEDs in two banks of seven, with the seven-segment display between them. LED centers are **7 mm** apart within each bank. The two terminal blocks and the seven segment resistors are on the bottom side. [PCB layout](PCB1.PcbDoc)

![Altium 3D view of the PCB component placement](../media/images/pcb_assembled.png)

*Altium 3D view showing the LED banks, central display footprint, and decoder circuitry.*

![Altium routing view showing both copper layers from the top](../media/images/pcb_top.png)

*Top view of the routing, with top copper in red and bottom copper in blue.*

| Project file | Contents |
| --- | --- |
| [ActiveBOM](ActiveBOM.BomDoc) | Altium bill-of-materials configuration |
| [Documentation job](Documentation.OutJob) | Schematic and PCB prints, plus rule-check report configuration |
| [Fabrication job](Fabrication.OutJob) | Fabrication drawing, Gerber, NC drill, and ODB++ output configuration |
| [Assembly job](Assembly.OutJob) | Assembly drawings, pick-and-place, BOM, and IPC-D-356 output configuration |

## Known limitations and Rev 2 ideas

- **WS2812B data level:** `DIN` goes from a 3.3 V GPIO straight into WS2812Bs powered at 5 V. The original WS2812B datasheet specifies an input-high threshold of 0.7 × VDD (about 3.5 V), so 3.3 V is out of spec. The newer WS2812B-V5 specifies 0.63 × VDD (about 3.15 V), which 3.3 V clears with little margin. It works in practice, but a 74AHCT125 buffer on `DIN` would give a proper 5 V logic level.
- **Power from USB:** the display shares the LaunchPad's USB-derived 5 V rail. That's fine at the current low LED intensities, but brighter patterns would need a dedicated 5 V supply.
- **Decoder supply current:** all segment current flows through `U16`'s supply pin. With all seven segments lit (the startup `8`), each 330 Ω branch draws about 8 mA, so `U16` carries roughly 55–60 mA. That is above the CD74HC4511's 50 mA absolute-maximum VCC/GND current. Raising `R8`–`R14` to about 470 Ω would bring it under the limit, at the cost of some brightness.

## References

- [Schematic PDF](racecar_shiftlight_schematic_pdf.pdf): page 1 WS2812B chain; page 2 power LED, pull-up resistors, BCD decoder and seven-segment display; page 3 screw terminal blocks and low-side switches
- [WS2812B-V5 datasheet](https://www.world-semi.com/web/userfiles/productfile/WS2812B_V5WDatasheet_V6.1_EN.pdf#page=4) (data protocol on page 4)
- [CD74HC4511 decoder datasheet](https://www.ti.com/lit/ds/symlink/cd74hc4511.pdf#page=10) (truth table on page 10)
- [SC56-11SURKWA display datasheet](https://www.kingbrightusa.com/images/catalog/SPEC/SC56-11SURKWA.pdf#page=1) (pinout)
- [NUD3124 low-side switch datasheet](https://www.onsemi.com/download/data-sheet/pdf/nud3124-d.pdf)
- [TE 284414-4 terminal block](https://www.te.com/en/product-284414-4.html)
