% Model preload for racecar_shiftlight.slx. Define the LED patterns and
% drivetrain parameters used by the Simulink model.
%
% Each pixel uses 24 ePWM8 compare counts, one per color bit. The byte
% order is green, red, blue (GRB), with the most significant bit first.
% A count of 20 sends a short pulse (bit 0). A count of 40 sends a long
% pulse (bit 1). The positions of the 40s set each channel's intensity.
% For example, red_day encodes [0, 30, 0] in GRB order.
%
% A strip frame has 14 * 24 = 336 color entries and 60 zero compare
% counts at the end. The zero-count tail holds the data line low for reset.
zeros = linspace(0,0,60);

% High-intensity presets. A color name describes one pixel, while all_*
% patterns repeat that pixel across the strip and append the reset tail.
amber = [20 20 40 20 20 40 20 20 40 40 40 40 40 40 40 20 20 20 20 20 20 20 20 20];
all_amber = [amber amber amber amber amber amber amber amber amber amber amber amber amber amber zeros];
red = [20 20 20 20 20 20 20 20 40 40 40 40 40 40 40 20 20 20 20 20 20 20 20 20];
green = [40 40 40 40 40 40 40 20 20 20 20 20 20 20 20 20 20 20 20 20 20 20 20 20];
blue = [20 20 20 20 20 20 20 20 20 20 20 20 20 20 20 20 40 40 40 40 40 40 40 20];
all_red = [red red red red red red red red red red red red red red zeros];
all_blue = [blue blue blue blue blue blue blue blue blue blue blue blue blue blue zeros];
all_green = [green green green green green green green green green green green green green green zeros];
% Day palette. rgb_day is the full symmetric color pattern. red_day_all
% is the red frame used when the model flashes the strip at stage 8.
green_day = [20 20 20 40 40 20 40 20 20 20 20 20 20 20 20 20 20 20 20 20 20 20 20 20];
red_day = [20 20 20 20 20 20 20 20 20 20 20 40 40 40 40 20 20 20 20 20 20 20 20 20];
blue_day = [20 20 20 20 20 20 20 20 20 20 20 20 20 20 20 20 20 20 20 40 40 40 40 20];
rgb_day = [green_day green_day red_day red_day blue_day blue_day blue_day blue_day blue_day blue_day red_day red_day green_day green_day zeros];
red_day_all = [red_day red_day red_day red_day red_day red_day red_day red_day red_day red_day red_day red_day red_day red_day zeros];

% stageN_day lights N pairs, from the ends toward the center. The middle
% linspace(20,20,...) sends 24 zero bits for each unlit pixel. Stage 1
% leaves 12 unlit pixels (288 entries), and each next stage removes 48.
stage1_day = [green_day linspace(20,20,288) green_day zeros];
stage2_day = [green_day green_day linspace(20,20,240) green_day green_day zeros];
stage3_day = [green_day green_day red_day linspace(20,20,192) red_day green_day green_day zeros];
stage4_day = [green_day green_day red_day red_day linspace(20,20,144) red_day red_day green_day green_day zeros];
stage5_day = [green_day green_day red_day red_day blue_day linspace(20,20,96) blue_day red_day red_day green_day green_day zeros];
stage6_day = [green_day green_day red_day red_day blue_day blue_day linspace(20,20,48) blue_day blue_day red_day red_day green_day green_day zeros];
stage7_day = [green_day green_day red_day red_day blue_day blue_day blue_day blue_day blue_day blue_day red_day red_day green_day green_day zeros];
% Lower-intensity night palette. rgb_night holds a multicolor frame, and
% red_night_all supplies the red flash frame for night mode.
green_night = [20 20 20 20 20 40 20 20 20 20 20 20 20 20 20 20 20 20 20 20 20 20 20 20];
red_night = [20 20 20 20 20 20 20 20 20 20 20 20 20 20 40 20 20 20 20 20 20 20 20 20];
blue_night = [20 20 20 20 20 20 20 20 20 20 20 20 20 20 20 20 20 20 20 20 20 40 20 20];
rgb_night = [green_night green_night red_night red_night blue_night blue_night blue_night blue_night blue_night blue_night red_night red_night green_night green_night zeros];
red_night_all = [red_night red_night red_night red_night red_night red_night red_night red_night red_night red_night red_night red_night red_night red_night zeros];

% Alternate multicolor night progression retained for reference.
% stage1_night = [green_night linspace(20,20,288) green_night zeros];
% stage2_night = [green_night green_night linspace(20,20,240) green_night green_night zeros];
% stage3_night = [green_night green_night red_night linspace(20,20,192) red_night green_night green_night zeros];
% stage4_night = [green_night green_night red_night red_night linspace(20,20,144) red_night red_night green_night green_night zeros];
% stage5_night = [green_night green_night red_night red_night blue_night linspace(20,20,96) blue_night red_night red_night green_night green_night zeros];
% stage6_night = [green_night green_night red_night red_night blue_night blue_night linspace(20,20,48) blue_night blue_night red_night red_night green_night green_night zeros];
% stage7_night = [green_night green_night red_night red_night blue_night blue_night blue_night blue_night blue_night blue_night red_night red_night green_night green_night zeros];

% stageN_night fills the same N pairs with dim red pixels.
stage1_night = [red_night linspace(20,20,288) red_night zeros];
stage2_night = [red_night red_night linspace(20,20,240) red_night red_night zeros];
stage3_night = [red_night red_night red_night linspace(20,20,192) red_night red_night red_night zeros];
stage4_night = [red_night red_night red_night red_night linspace(20,20,144) red_night red_night red_night red_night zeros];
stage5_night = [red_night red_night red_night red_night red_night linspace(20,20,96) red_night red_night red_night red_night red_night zeros];
stage6_night = [red_night red_night red_night red_night red_night red_night linspace(20,20,48) red_night red_night red_night red_night red_night red_night zeros];
stage7_night = [red_night red_night red_night red_night red_night red_night red_night red_night red_night red_night red_night red_night red_night red_night zeros];

% Alternate dim presets. The _dim, _dim1, and _dim2 suffixes identify
% different channel values chosen for each color.
red_dim = [20 20 20 20 20 20 20 20 20 20 20 20 40 40 40 20 20 20 20 20 20 20 20 20];
red_dim1 = [20 20 20 20 20 20 20 20 20 20 20 40 40 40 40 20 20 20 20 20 20 20 20 20];
red_dim2 = [20 20 20 20 20 20 20 20 20 20 40 40 40 40 40 20 20 20 20 20 20 20 20 20];

green_dim = [20 20 20 20 40 40 40 20 20 20 20 20 20 20 20 20 20 20 20 20 20 20 20 20];
green_dim1 = [20 20 20 40 40 20 40 20 20 20 20 20 20 20 20 20 20 20 20 20 20 20 20 20];
green_dim2 = [20 20 40 40 40 40 40 20 20 20 20 20 20 20 20 20 20 20 20 20 20 20 20 20];

blue_dim = [20 20 20 20 20 20 20 20 20 20 20 20 20 20 20 20 20 20 20 20 40 40 40 20];
blue_dim1 = [20 20 20 20 20 20 20 20 20 20 20 20 20 20 20 20 20 20 20 40 40 40 40 20];
blue_dim2 = [20 20 20 20 20 20 20 20 20 20 20 20 20 20 20 20 20 20 20 20 40 40 20 20];

% one_off encodes black as 24 data bits. all_off sends black to all 14
% pixels and appends the reset tail. The model uses it for stage 0 and
% for the off phase of the stage 8 flash.
one_off = [linspace(20, 20, 24)];
all_off = [one_off one_off one_off one_off one_off one_off one_off one_off one_off one_off one_off one_off one_off one_off zeros]; 

% Alternate dim strip patterns. The unsuffixed stage1 to stage3 build
% consecutive groups of five green, five red, and four blue pixels.
rgb = [green_dim1 green_dim1 green_dim1 green_dim1 green_dim1 red_dim2 red_dim2 red_dim2 red_dim2 red_dim2 blue_dim1 blue_dim1 blue_dim1 blue_dim1 zeros];
red_all = [red_dim2 red_dim2 red_dim2 red_dim2 red_dim2 red_dim2 red_dim2 red_dim2 red_dim2 red_dim2 red_dim2 red_dim2 red_dim2 red_dim2 zeros];

stage_dim_day = [green_dim1 green_dim1 red_dim2 red_dim2 blue_dim1 blue_dim1 blue_dim1 blue_dim1 blue_dim1 blue_dim1 red_dim2 red_dim2 green_dim1 green_dim1 zeros];
stage1 = [green_dim1 green_dim1 green_dim1 green_dim1 green_dim1 linspace(20,20,216) zeros];
stage2 = [green_dim1 green_dim1 green_dim1 green_dim1 green_dim1 red_dim2 red_dim2 red_dim2 red_dim2 red_dim2 linspace(20,20,96) zeros];
stage3 = [green_dim1 green_dim1 green_dim1 green_dim1 green_dim1 red_dim2 red_dim2 red_dim2 red_dim2 red_dim2 blue_dim1 blue_dim1 blue_dim1 blue_dim1 zeros];

% Load the exported Simulink signal duty_cycle_table. The shift-light
% subsystem writes the selected frame here for DMA to stream to ePWM8.
load('shiftlight_table.mat');





% Nominal transmission ratios for gears 1 through 6. The active gear
% detector uses the acceptance ranges in gear calc2's Interval Test blocks.
first_gear_ratio = 3.267;
second_gear_ratio = 2.04;
third_gear_ratio = 1.429;
forth_gear_ratio = 1.073;
fifth_gear_ratio = 0.83;
sixth_gear_ratio = 0.647;

% gear calc2 uses the final drive and tire radius to infer the gear ratio.
final_drive_ratio = 4.765;

tire_radius = 0.31265; % Meters, based on a 215/45R17 tire.

