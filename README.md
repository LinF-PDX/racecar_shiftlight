# Racecar Shift Light and Gear Indicator

A Formula 1–style shift light and gear indicator for **2013-2015 Acura ILX 6MT / Honda Civic Si**.

[**Electrical design**](racecar_shiftlight_altium/README.md) · [**Mechanical design**](mechanical) · [**Firmware**](src/README.md)

## System overview

The TI Delfino F28379D LaunchPad reads engine RPM, front wheel speeds, clutch status, and low-beam status from the vehicle CAN bus at 500 kbit/s. The Simulink firmware uses Stateflow to select the shift-light stage and estimate the current gear.

- **Shift light.** 14 WS2812B LEDs driven by PWM signal from TI LaunchPad. The first pair of LEDs lights at 5,400 RPM. Another pair lights every 200 RPM through 6,600 RPM, filling from the outside toward the center. The full bar flashes red at 6,800 RPM and above.

- **Gear indicator.** The seven-segment display shows the estimated current gear. The current gear is calculated from engine RPM and driven wheel speeds, then checks it against the configured ranges for gears 1–6. A debounced clutch signal and a vehicle-speed threshold govern when the gear search starts.

- **Day and night modes.** Low-beam status selects the shift-light color and intensity pattern. A separate PWM signal adjusts the seven-segment display brightness through the decoder’s blanking input.

## Mechanical design

The custom enclosure was designed to house the display assembly.

- **Enclosure and lid (STL).** [Enclosure body](mechanical/racecar_shiftlight_enclosure_v3.stl) · [Lid](mechanical/racecar_shiftlight_lid_v3.stl)
- **Reference geometry (STEP).** [Display PCB](mechanical/racecar_shiftlight_pcb/racecar_shiftlightPCB.step) · [TI F28379D LaunchPad](mechanical/ti_launchpad/LAUNCHXL-F28379D.STEP)

## In-car demo

- **Dashboard photo** — *Pending.* Installed display and mounting position.
- **Startup video** — *Pending.* LED sweep and seven-segment display check.
- **Driving video** — *Pending.* Gear changes and RPM-based shift-light progression.
