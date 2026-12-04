# Shift-light software architecture

The Simulink model decodes live CAN frames, estimates the engaged gear, and drives a seven-segment gear display and a 14-LED WS2812B shift light. It runs on a TI F28379D LaunchPad with a **1 ms fixed step**. Stateflow handles gear selection and RPM staging. The ePWM peripheral and DMA handle the timing of the WS2812B signal. [Simulink model](racecar_shiftlight.slx)

## Signal flow

```mermaid
flowchart LR
    CAN["Vehicle CAN"] --> RX["CAN Receive / CAN Unpack"]
    RX -->|"RPM, front wheel speeds, clutch"| GEAR["gear calc2"]
    GEAR -->|"Gear code"| DISPLAY["Seven-segment display"]
    RX -->|"RPM and low beams"| SHIFT["shiftlight control"]
    SHIFT -->|"Compare table"| PWM["DMA + ePWM8"]
    PWM --> LED["WS2812B shift light"]
    RX -->|"Low beams"| BRIGHTNESS["Display brightness PWM"]
    BRIGHTNESS --> DISPLAY
```

The four receive blocks use `CAN_B` at 500 kbit/s with standard 11-bit IDs. Each receive block triggers a function-call subsystem that decodes its frame using the signal layout in the DBC. [Acura ILX CAN database](../acura_ilx_2013.dbc)

| CAN ID | Signal | Used for |
| --- | --- | --- |
| `0x17C` | `ENGINE_RPM` | Gear-ratio estimate and shift-light stage |
| `0x1D0` | `WHEEL_SPEED_FL`, `WHEEL_SPEED_FR` | Vehicle speed estimate |
| `0x13C` | `CLUTCH_STATUS_n` | Clutch debounce and gear selection |
| `0x164` | `LOW_BEAM_STATUS` | Day/night selection for both displays |

## Gear estimation in `gear calc2`

### Calculate the transmission ratio

The model averages the two front wheel speeds, converts the result from km/h to m/s, and uses the configured tire radius of **0.31265 m** to estimate wheel RPM. With the **4.765** final-drive ratio, engine RPM and wheel RPM give the estimated transmission ratio.

```text
Vehicle speed (m/s) = (front-left km/h + front-right km/h) / (2 × 3.6)
Wheel RPM           = vehicle speed × 60 / (2π × tire radius)
Estimated ratio     = engine RPM / (wheel RPM × final-drive ratio)
```

Six `Interval Test` blocks report which gear range contains that estimate. At **3,500 RPM and 60 km/h**, for example, the estimate is **1.44**, inside the third-gear range. The Stateflow chart uses the clutch and speed inputs to decide when to act on that match.

| Gear | Accepted ratio, inclusive |
| --- | --- |
| 1 | 3.10–3.50 |
| 2 | 1.94–2.19 |
| 3 | 1.40–1.55 |
| 4 | 1.05–1.15 |
| 5 | 0.82–0.88 |
| 6 | 0.63–0.69 |

### Debounce the clutch and select a gear

`gear calc2` inverts the active-low `CLUTCH_STATUS_n` signal. The resulting `1` means the pedal is pressed and `0` means it is released. In `clutch_debounce`, a change starts a **200 ms** timer while the output holds its previous value. If the input returns to its previous state during that window, the chart cancels the change. The same rule applies to pressing and releasing the pedal.

```mermaid
stateDiagram-v2
    state "Start_Up · display 8" as Startup
    state "Neutral · output 0" as Neutral
    state "Clutch_Out · wait for release" as Wait
    state "Clutch_In · search for gear" as Search
    state "Gear_Out · output gear 1–6" as Engaged

    [*] --> Startup
    Startup --> Neutral: After 3 s
    Neutral --> Wait: Pedal pressed
    Wait --> Search: Pedal released at 5 m/s or faster
    Search --> Engaged: A gear range matches
    Search --> Wait: Pedal pressed
    Search --> Neutral: After 200 ms without a match
    Engaged --> Wait: Pedal pressed
    Engaged --> Search: Ratio leaves the selected range
```

The diagram uses debounced pedal states. The **5 m/s (18 km/h)** gate applies when the chart moves from waiting for clutch release into gear detection. Each `In_First` through `In_Sixth` state under `Gear_Out` supplies the corresponding gear number. When the estimate leaves the selected range, the chart clears the output to `0` and searches again. The **200 ms search window** starts on entry to `Clutch_In` and is separate from clutch debounce.

### Drive the seven-segment display

The chart in the top-level `Subsystem` translates `current_gear` into four active-low digit signals, `D3_IN` through `D0_IN`. For example, third gear sends `1100` in `D3`-to-`D0` order, the active-low form of the binary digit `0011`. The chart has an explicit no-gear output and an `8` for the three-second startup check.

`LOW_BEAM_STATUS` selects the `7seg_day` or `7seg_night` pulse generator. Both have a **10 ms period (100 Hz)**. Their configured GPIO high-time settings are **40% in day mode** and **90% in night mode**. The selected waveform goes to `7seg_brightness_pwm` on GPIO130.

## From engine RPM to WS2812B PWM

For the first three seconds, `shiftlight control/MATLAB Function` ramps from **5,200 to 6,750 RPM**, holds, and ramps back down, spending one second on each phase. It then passes live `ENGINE_RPM` to the stage chart.

| RPM | Stage | LED behavior |
| --- | --- | --- |
| Below 5,400 | 0 | Off |
| 5,400 to below 6,800 | 1–7 | First pair at 5,400 RPM, then one more pair every 200 RPM through 6,600 RPM. Pairs fill from the outside toward the center. |
| 6,800 and above | 8 | All 14 LEDs flash red on a 150 ms cycle with equal on and off times. |

The stage and low-beam status select a precomputed pattern. Day stages fill green, red, and blue pairs. Night stages fill red pairs at lower intensity. Each pattern has **396 compare values**. The first `14 × 24 = 336` values encode the LED color bits, and the last 60 are zeros for the reset interval. Within the color data, a compare count of `20` encodes the short pulse and `40` encodes the long pulse. [MATLAB pattern definitions](color_ws2812.m)

The selected pattern is written to `duty_cycle_table`. On each ePWM8 trigger, DMA channel 1 copies the next entry into the peripheral’s `CMPA` register. ePWM8 counts up and down to a period register value of `63`. A fixed compare count of `20` gives a nominal duty of **20/63 (about 32%)**, and `40` gives **40/63 (about 63%)**. The resulting signal leaves the MCU on `ePWM8B` (GPIO15). As RPM changes, the stage chart switches the sequence of short and long pulses sent to the LEDs. [Generated DMA setup](racecar_shiftlight_ert_rtw/MW_c28xx_dma.c) · [Generated PWM pin setup](racecar_shiftlight_ert_rtw/MW_c28xx_pwm.c)

## Development setup

### Software and toolchain

The saved model and generated firmware use the **R2023b** toolchain on Windows.

| Component | Version or requirement |
| --- | --- |
| MATLAB and Simulink | R2023b (23.2) |
| Model dependencies | Stateflow, Vehicle Network Toolbox, and C2000 Microcontroller Blockset for R2023b |
| Firmware generation | MATLAB Coder, Simulink Coder, and Embedded Coder for R2023b. The model uses `ert.tlc`. |
| TI Code Composer Studio (CCS) | **12.2.0**, the version MathWorks verified with R2023b |
| TI C28x Code Generation Tools | **22.6.0.LTS**, recorded in the generated CCS project and linker map |
| TI C2000Ware | **4.03.00.00**, referenced by the generated makefile |
| Hardware target | TI Delfino F28379D LaunchPad, `c28xCPU1` |

[MathWorks toolchain compatibility](https://www.mathworks.com/help/ti-c2000/gs/CCS-MATLAB-versions.html) · [Embedded Coder requirements](https://www.mathworks.com/support/requirements/embedded-coder.html) · [Generated CCS project](racecar_shiftlight_ert_rtw/CCS_Project/.cproject) · [Linker map](racecar_shiftlight_ert_rtw/racecar_shiftlight.map)

### Open, build, and deploy

1. Install the software above. In MATLAB R2023b, run `c2000setup` and use the wizard to register the TI tools and C2000Ware installation. [MathWorks hardware setup](https://www.mathworks.com/help/ti-c2000/ug/install-support-for-c2000-processors.html)
2. With the repository root as MATLAB’s current folder, open the model from `src`. The model’s `PreLoadFcn` runs `color_ws2812.m`, which loads `shiftlight_table.mat` and supplies the LED patterns and drivetrain parameters. [Workspace data](shiftlight_table.mat)

   ```matlab
   cd('src')
   open_system('racecar_shiftlight')
   ```

3. If the checkout has moved, point the `CAN Unpack1` block in each of the four CAN function-call subsystems at the DBC in the repository root. The saved blocks use an absolute path. [CAN database](../acura_ilx_2013.dbc)
4. Check **Model Settings → Hardware Implementation** for the F28379D LaunchPad and `c28xCPU1`. To compile only, set **Target Hardware Resources → Build options → Build action** to **Build** and press **Ctrl+B**. To deploy to a connected LaunchPad, use **Hardware → Build, Deploy & Start**. [MathWorks build options](https://www.mathworks.com/help/ti-c2000/ref/sect-hw-imp-pane-c28x-build-options.html) · [LaunchPad deployment](https://www.mathworks.com/help/ti-c2000/ug/getting-started-with-C2000-example.html)

Build from the `.slx` to regenerate the local tool and source paths. The checked-in C build reports model revision `1.103`, and the saved model is revision `1.104`. [Generated makefile](racecar_shiftlight_ert_rtw/racecar_shiftlight.mk)

### Bench checks

| Check | Expected behavior |
| --- | --- |
| Power on with the display connected | The gear digit shows `8` for three seconds while the shift LEDs sweep. |
| Step a bench RPM input across 5,400 and 6,800 RPM after startup | The first LED pair turns on at 5,400 RPM. All 14 flash red at 6,800 RPM. |
| Change the clutch input for less than 200 ms | `clutch_debounced` holds its previous value. |
| Switch low-beam status with a fixed RPM input | The LED pattern switches between day and night, and the seven-segment brightness PWM changes. |
