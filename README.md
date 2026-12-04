# CAN Shift Light and Gear Indicator

A Formula 1–style display for **2013-2015 Acura ILX 6MT/Honda Civic Si**. It uses vehicle CAN data to drive a 14-LED shift light and display the estimated gear on a seven-segment digit.

[**Electrical design**](racecar_shiftlight_altium/README.md) · [**Mechanical design**](#mechanical-design) · [**Firmware**](src/README.md)

## System overview

The TI Delfino F28379D LaunchPad reads engine RPM, front wheel speeds, clutch status, and low-beam status from the vehicle CAN bus at 500 kbit/s. The Simulink firmware uses Stateflow to select the shift-light stage and estimate the current gear.

- **Shift light.** The first pair of WS2812B LEDs lights at 5,400 RPM. Another pair lights every 200 RPM through 6,600 RPM, filling from the outside toward the center. The full bar flashes red at 6,800 RPM and above.
- **Gear indicator.** The firmware derives an estimated transmission ratio from engine RPM and front wheel speeds, then compares it with the ranges for gears 1–6. A debounced clutch signal and a vehicle-speed threshold govern when the gear search starts.
- **Day and night modes.** Low-beam status selects the shift-light color and intensity pattern. A separate PWM signal adjusts the seven-segment display brightness through the decoder’s blanking input.

Lin Fu designed and hand-soldered the **127 × 25.4 mm** two-layer display PCB, developed the firmware, and modeled the enclosure. The display board takes a regulated 5 V supply and uses a hardware BCD decoder to drive the gear digit.

## Mechanical design

The custom enclosure was modeled in CAD to house the display assembly. The CAD files are pending addition to this repository.

## In-car demo

- **Dashboard photo** — *Pending.* Installed display and mounting position.
- **Startup video** — *Pending.* LED sweep and seven-segment display check.
- **Driving video** — *Pending.* Gear changes and RPM-based shift-light progression.
