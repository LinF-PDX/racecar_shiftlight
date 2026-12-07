# Shift-light electrical design

The **Rev 1.0 display PCB** carries fourteen WS2812B RGB LEDs and a single-digit seven-segment gear indicator. A separate TI F28379D LaunchPad supplies the display control signals. The board accepts a regulated 5 V supply at `J1` and shares ground with the controller. Vehicle CAN connects through the external controller interface. [Altium project](racecar_shiftlight.PrjPcb) · [Schematic PDF](racecar_shiftlight_schematic_pdf.pdf) · [Firmware documentation](../src/README.md)

![Hand-assembled shift-light PCB above an unpopulated board](../media/images/pcb_actual.png)

*Rev 1.0 hardware. The hand-assembled display board is shown above a bare PCB.*

## Electrical architecture

```mermaid
flowchart LR
    CAN["Vehicle CAN"] --> MCU["External F28379D controller"]
    MCU -->|"J1.2 · DIN"| R1["R1 · 330 Ω series"] --> RGB["U1–U14 · WS2812B chain"]
    MCU -->|"J2.1–J2.4 · gear bits"| BCD["U18/U19 · inverting switches"]
    MCU -->|"J1.3 · brightness PWM"| BLANK["U17 · blanking switch"]
    BCD -->|"D0–D3"| DEC["U16 · BCD decoder"]
    BLANK -->|"BL_n"| DEC
    DEC -->|"R8–R14 · 330 Ω each"| DIGIT["U15 · gear digit"]
    SUPPLY["Regulated 5 V"] -->|"J1.1 · 5V"| RAIL["Display PCB rail"]
    RAIL --> RGB
    RAIL --> DEC
```

The `5V` rail feeds the RGB LEDs, the BCD decoder, the logic pull-ups, and the power indicator. `D1` and its 330 Ω series resistor `R6` form the power indicator. The schematic estimates about **9 mA** in this branch using a 2 V LED forward drop. [Schematic, page 2](racecar_shiftlight_schematic_pdf.pdf#page=2)

## Connector pinout

`J1` and `J2` are four-position TE Connectivity `284414-4` screw terminal blocks with 3.5 mm pitch. The MCU GPIO column uses the firmware's signal mapping. [Schematic, page 3](racecar_shiftlight_schematic_pdf.pdf#page=3) · [Terminal block specifications](https://www.te.com/en/product-284414-4.html)

| Pin | PCB signal | External connection |
| --- | --- | --- |
| J1.1 | `5V` | Regulated 5 V input |
| J1.2 | `DIN` | GPIO15 (`ePWM8B`), serial data for the RGB chain |
| J1.3 | `7_SEG_BRIGHTNESS_PWM` | GPIO130, gear-display blanking PWM |
| J1.4 | `GND` | Supply return and controller ground |
| J2.1 | `D0_IN` | GPIO125, least significant gear bit |
| J2.2 | `D1_IN` | GPIO124 |
| J2.3 | `D2_IN` | GPIO59 |
| J2.4 | `D3_IN` | GPIO58, most significant gear bit |

## WS2812B shift light

`DIN` passes through **R1 (330 Ω)** to the first pixel, `U1`. Each pixel takes its own color word from the incoming stream and forwards the remaining data to the next pixel. The `DOUT_U7` net carries data across the gap for the gear digit to `U8`. `U14` is the final pixel. [Schematic, page 1](racecar_shiftlight_schematic_pdf.pdf#page=1) · [WS2812B data protocol](https://www.world-semi.com/web/userfiles/productfile/WS2812B_V5WDatasheet_V6.1_EN.pdf#page=4)

Each pixel has a **100 nF** bypass capacitor across its supply (`C2`–`C15`). `C1` adds **1 µF** at the first pixel. The firmware's ePWM8 output carries the color and intensity data for both day and night modes. [Firmware PWM architecture](../src/README.md#from-engine-rpm-to-ws2812b-pwm)

## Seven-segment gear display

### Gear bits and segment drive

`U18` and `U19` are dual `SZNUD3124DMT1G` low-side switches. Each input drives a switch that pulls the corresponding decoder input to ground when the MCU signal is high. When the switch is off, a **10 kΩ** pull-up (`R2`–`R5`) raises the decoder input to 5 V. This gives the decoder an inverted copy of the four MCU signals in the board's 5 V logic domain. [Schematic, pages 2–3](racecar_shiftlight_schematic_pdf.pdf#page=2) · [Switch datasheet](https://www.onsemi.com/download/data-sheet/pdf/nud3124-d.pdf)

| Firmware output | MCU pins `D3_IN`–`D0_IN` | Decoder pins `D3`–`D0` | Display |
| --- | --- | --- | --- |
| Third gear | `1100` | `0011` | `3` |
| Startup check | `0111` | `1000` | `8` |
| No gear selected | `0000` | `1111` | Blank |

`U16` (`CD74HC4511M96`) decodes the BCD inputs and sources current into the seven segments of `U15` (`SC56-11SURKWA`). `R8`–`R14` are **330 Ω** series resistors, one per segment. Both display cathodes connect to ground, and the decimal-point pin is left open. The decoder's latch enable is tied low for continuous decoding. Its lamp-test input is tied high. `C16` (1 µF) and `C17` (100 nF) bypass the decoder supply. [Schematic, page 2](racecar_shiftlight_schematic_pdf.pdf#page=2) · [Decoder truth table](https://www.ti.com/lit/ds/symlink/cd74hc4511.pdf#page=10) · [Display pinout](https://www.kingbrightusa.com/images/catalog/SPEC/SC56-11SURKWA.pdf#page=1)

### Brightness control

One channel of `U17` pulls the decoder's active-low blanking input, `BL_n`, to ground when GPIO130 is high. `R7` (10 kΩ) pulls `BL_n` back to 5 V when the switch is off. The gear digit is therefore enabled during the **low** portion of the controller's 100 Hz PWM cycle. The RGB pixels receive their brightness through `DIN`. [Schematic, pages 2–3](racecar_shiftlight_schematic_pdf.pdf#page=2) · [Firmware brightness settings](../src/README.md#drive-the-seven-segment-display)

| Mode | GPIO130 high time | Nominal gear-display enable time |
| --- | --- | --- |
| Day | 40% (4 ms) | 60% (6 ms) |
| Night | 90% (9 ms) | 10% (1 ms) |

## PCB layout and outputs

The board is **127 × 25.4 mm** with top and bottom copper layers. The top side places the RGB LEDs in two banks of seven, with the gear digit between them. LED centers are spaced **7 mm** apart within each bank. The two terminal blocks and seven segment resistors are placed on the bottom side. [PCB layout](PCB1.PcbDoc)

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
