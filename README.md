# Racecar Shift Light & Gear Indicator

An F1-style LED shift light and gear-position display for the **2013–2015 Acura ILX 6-speed manual / Honda Civic Si**. It connects to the car's CAN bus and reads engine RPM, wheel speeds, clutch and headlight status, so no extra sensors are needed.

![Finished shift light: display PCB as the front panel of the 3D-printed enclosure](media/images/enclosure.jpg)

**Status:** Rev 1.0 hardware is built and running in the car. The PCB was designed in Altium, fabricated and hand-assembled. The firmware runs on a TI F28379D LaunchPad that sits inside the 3D-printed enclosure.

[**Demo**](#demo) · [**Electrical design**](racecar_shiftlight_altium/README.md) · [**Firmware**](src/README.md) · [**Enclosure**](#enclosure)

## Demo

https://github.com/user-attachments/assets/9fa75653-f056-4ed5-aac5-50d2457ea57b

## Highlights

- **Custom PCB (Altium):** a 2-layer, 127 × 25.4 mm display board with 14 WS2812B RGB LEDs and a 7-segment gear digit. The digit is driven through a BCD decoder with 3.3 V → 5 V level shifting and PWM dimming.
- **CAN bus decoding:** engine RPM, front wheel speeds, the clutch switch and low-beam status are decoded from the car's 500 kbit/s CAN bus using a DBC file.
- **Model-based firmware:** the logic is a Simulink and Stateflow model, which Embedded Coder turns into C for a TI C2000 microcontroller.
- **Zero-CPU LED driver:** DMA streams a precomputed bit pattern into an ePWM compare register. This generates the WS2812B's timing-critical ~800 kHz serial protocol without bit-banging.
- **3D-printed enclosure:** a custom housing and lid (design iteration v3) that holds the LaunchPad, with the display PCB as the front panel.

## How it works

```mermaid
flowchart LR
    CAN["Car CAN bus<br/>500 kbit/s"] --> MCU["TI F28379D LaunchPad<br/>Simulink / Stateflow firmware"]
    subgraph PCB["Custom display PCB"]
        LEDS["14 × WS2812B<br/>shift light"]
        DIGIT["7-segment<br/>gear digit"]
    end
    MCU -->|"LED data (DMA + ePWM)"| LEDS
    MCU -->|"4-bit gear code + brightness PWM"| DIGIT
```

- **Shift light:** LEDs light in pairs from the outside in. The first pair turns on at 5,400 RPM, and another pair is added every 200 RPM up to 6,600 RPM. At 6,800 RPM and above, the whole bar flashes red.
- **Gear indicator:** the firmware estimates the gearbox ratio as engine RPM ÷ (front-wheel RPM × final-drive ratio) and matches it against a window for each of gears 1–6. A Stateflow state machine starts looking for a gear only after the clutch pedal is released at 5 km/h or faster, and it debounces the clutch switch for 200 ms. The digit is blank in neutral and while the clutch is pressed. It shows `8` during the 3-second power-on self-test.
- **Day and night modes:** with the low beams on, the LEDs switch to a dimmer, all-red pattern. The gear digit dims from 60% to 10% on-time.

See the [firmware README](src/README.md) for the gear-ratio math, state machine and LED timing. See the [electrical README](racecar_shiftlight_altium/README.md) for the schematic walkthrough and connector pinout.

## Build progress

**1. PCB design.** The 2-layer display board was laid out in Altium.

![Altium 3D view of the display PCB](media/images/pcb_assembled.png)

**2. Fabrication and assembly.** The hand-assembled Rev 1.0 board (top) is shown above a bare PCB.

![Hand-assembled Rev 1.0 PCB above a bare board](media/images/pcb_actual.png)

**3. Bench bring-up.** Power-on self-test: the LED RGB sweep.

https://github.com/user-attachments/assets/1af7eb67-335d-4154-9b45-db1dd71cfcd4

**4. Enclosure and in-car testing.** The LaunchPad and display PCB were packaged in the printed enclosure (photo at top) and tested on the road ([demo](#demo)).

## Repository layout

| Folder | What's inside | Opens with |
| --- | --- | --- |
| [`racecar_shiftlight_altium/`](racecar_shiftlight_altium) | Schematic, PCB layout, [schematic PDF](racecar_shiftlight_altium/racecar_shiftlight_schematic_pdf.pdf) | Altium Designer (the PDF opens anywhere) |
| [`src/`](src) | Simulink model, CAN database (`.dbc`), LED pattern script, auto-generated C code | MATLAB / Simulink R2023b + TI Code Composer Studio |
| [`mechanical/`](mechanical) | Enclosure and lid (STL), PCB and LaunchPad models (STEP) | Any slicer or CAD viewer |
| [`media/`](media) | Photos and renders used in these READMEs | Any image viewer |

## Enclosure

The enclosure holds the LaunchPad, and the display PCB is screwed on as its front panel. A cut-out in the side gives access to the LaunchPad's USB port for power and programming.

![Enclosure with the lid off, showing the LaunchPad wired to the back of the display PCB](media/images/rev1_prototype.jpg)

- **Print files (STL):** [enclosure body](mechanical/racecar_shiftlight_enclosure_v3.stl) · [lid](mechanical/racecar_shiftlight_lid_v3.stl)
- **Reference models (STEP):** [display PCB](mechanical/racecar_shiftlight_pcb/racecar_shiftlightPCB.step) · [TI F28379D LaunchPad](mechanical/ti_launchpad/LAUNCHXL-F28379D.STEP) (third-party model from Texas Instruments)

## Building it

Rebuilding the firmware requires MATLAB/Simulink R2023b with Stateflow, Vehicle Network Toolbox, Embedded Coder and the C2000 Microcontroller Blockset, plus TI Code Composer Studio. The [firmware README](src/README.md#development-setup) lists exact versions, build steps and bench checks. Editing the PCB requires Altium Designer.

## License

[MIT](LICENSE). Designed and built by Lin Fu.
