# ABS controller: from Model-in-the-Loop to Hardware-in-the-Loop

Engineering thesis project: **Design and Verification of an ABS Control System in a Hardware-in-the-Loop Environment**
AGH University of Krakow, Automatics and Robotics, 2026.

An anti-lock braking controller developed along the V-model. The vehicle and tyre model runs in real time on an FPGA, the controller runs on an STM32 microcontroller, and the two boards talk over SPI.

![Hardware-in-the-Loop test stand](docs/stand.jpg)

> **Po polsku:** projekt inżynierski — układ sterowania ABS zweryfikowany etapami MiL, SiL, PiL i HiL. Model pojazdu działa na FPGA (Nexys 4 DDR), regulator ze sterowaniem ślizgowym na STM32 (NUCLEO-G491RE), komunikacja przez SPI. Tekst pracy zostanie dodany po obronie.

## Highlights

- Half-car vehicle model with Burckhardt tyre friction (look-up table)
- Sliding-mode wheel slip controller with three-point estimation of the optimal slip
- Verification in four stages: MiL → SiL → PiL → HiL
- Fixed-point plant converted to Verilog with HDL Coder, controller C code generated with Embedded Coder
- Hardware-in-the-Loop results match the simulation within 0.1% of braking distance

## Architecture

![System architecture](docs/architecture.png)

| | Plant | Controller |
|---|---|---|
| Hardware | Nexys 4 DDR (Artix-7 XC7A100T) | NUCLEO-G491RE (STM32G491RE) |
| Arithmetic | fixed-point | single-precision floating point |
| Time step | 2⁻¹³ s | 2⁻¹⁰ s |

The boards exchange 16-byte frames protected with CRC-8 over SPI (mode 0, 1.33 MHz). The FPGA sends vehicle speed and acceleration, wheel speeds and friction coefficients; the STM32 sends back the front and rear braking torques.

![SPI frame layout](docs/spi_frame.png)

Labels in the figures are in Polish.

## V-model

![V-model](docs/v_model.png)

## Results

Braking from 40 m/s (144 km/h) on dry asphalt, simulation (MiL):

| | Braking time | Braking distance |
|---|---|---|
| Locked wheels | 5.34 s | 106.4 m |
| With ABS | 3.70 s | 75.2 m |

Hardware-in-the-Loop compared with simulation:

| Surface | Time HiL / MiL | Distance HiL / MiL |
|---|---|---|
| Dry asphalt | 3.702 / 3.700 s | 75.27 / 75.20 m |
| Wet asphalt | 5.342 / 5.341 s | 107.68 / 107.62 m |
| Snow | 22.359 / 22.342 s | 444.12 / 443.74 m |

![Braking on dry asphalt, HiL and MiL](docs/hil_vs_mil_dry.png)

**Implementation cost**

- FPGA: 5322 LUTs (8.4%), 841 flip-flops, 26 DSP48E1 (10.8%), no block RAM; timing met at 100 MHz
- STM32 at 170 MHz: one loop iteration with the SPI transfer takes 232 µs on average (about 24% of the 977 µs period)

**Delay study.** Delaying the braking torque in simulation has little effect up to about 5 ms. Slip oscillations appear from about 10 ms.

![Effect of torque delay on wheel slip](docs/delay_study.png)

## Repository layout

| Folder | Contents |
|---|---|
| `mil/` | Model-in-the-Loop model (double precision), scripts for plots and tables |
| `fixed_point/` | Fixed-point plant model and its comparison with double precision |
| `sil_pil/` | Software- and Processor-in-the-Loop models |
| `codegen/` | Controller model used to generate the C code |
| `fpga/` | Top module, SPI slave, constraints, Vivado script, HDL Coder output (`hdl/`), frame codec (`spi_codec/`) |
| `stm32/` | STM32CubeIDE project of the controller application |
| `hil/` | Recording of HiL signals, comparison with MiL, delay study, recorded data |
| `docs/` | Figures used in this description |

## Requirements

- MATLAB R2025b with Simulink, Stateflow, Control System Toolbox, Fixed-Point Designer, HDL Coder and Embedded Coder; the STM32 support package for PiL
- Vivado 2022.2, STM32CubeIDE
- Nexys 4 DDR, NUCLEO-G491RE, five jumper wires

## Running

### Simulation (MiL)

In `mil/`, run `uno_data`, open `mil_double_s5.slx` and start the simulation. The surface is set by `nawierzchnia` in `uno_data.m` (1 dry asphalt, 2 wet asphalt, 3 dry concrete, 4 wet cobblestone, 5 dry cobblestone, 6 snow, 7 ice). The `Constant` block selects the braking mode: 1 step torque, 2 square wave, 3 ABS.

### SiL and PiL

In `sil_pil/`, run `uno_data` and open `sil_zamk.slx` (SiL) or `pil_zamk.slx` (PiL). `sil_zamk.slx` needs *Model Settings → Solver → Automatically handle rate transition for data transfer* enabled; do the same in `pil_zamk.slx` if Simulink reports a rate transition error. PiL also needs the STM32 support package pointed at your own CubeMX `.ioc` file.

### Hardware-in-the-Loop

1. Wire the boards:

   | STM32 | Nexys 4 DDR (Pmod JA) | Signal |
   |---|---|---|
   | PB12 | JA1 | CS |
   | PA7 | JA2 | MOSI |
   | PA6 | JA3 | MISO |
   | PB3 | JA4 | SCLK |
   | GND | GND | ground |

2. Program the FPGA with a ready bitstream from `fpga/bitstreams/` (`abs_dry_asphalt.bit`, `abs_wet_asphalt.bit`, `abs_snow.bit`; the surface is built into the bitstream), or build it yourself: `vivado -mode batch -source fpga/create_project.tcl`. The committed HDL in `fpga/hdl/` is generated for dry asphalt; for another surface regenerate it as described below.
3. Set switch SW2 to 1 so that the torques come from the controller. CPU RESET restarts the manoeuvre at 40 m/s; BTNL changes what the seven-segment display shows (speed, wheel speed, good and bad SPI frames).
4. Build and flash the project in `stm32/`.
5. Set the serial port in `hil/hil_nagranie.m`, record a run and compare it with the simulation using `hil/hil_porownanie_mil.m`.

### Generating the HDL and running the testbench

In MATLAB, from `fixed_point/` (the surface is `nawierzchnia` in `uno_data.m`):

```matlab
uno_data
load_system('mil_fpt')
set_param('mil_fpt','StopTime','30308*2^-13')   % testbench length, about 3.7 s
makehdl('mil_fpt/model_fpga','TargetDirectory','hdlsrc')
makehdltb('mil_fpt/model_fpga','TargetDirectory','hdlsrc')
close_system('mil_fpt',0)
```

Copy the `.v` and `.dat` files from `fixed_point/hdlsrc/mil_fpt/` into `fpga/hdl/`. The testbench can be run there with the Vivado simulator:

```sh
xvlog *.v
xelab model_fpga_tb -s tb
xsim tb -R
```

It compares the six plant outputs with the Simulink fixed-point model and ends with `TEST COMPLETED (PASSED)`.

### Generating the controller C code

In MATLAB, from `fixed_point/` (the parameters come from `uno_data.m`):

```matlab
uno_data
cd ../codegen
load_system('solo_reg_hil')
slbuild('solo_reg_hil')
```

The code appears in `codegen/solo_reg_hil_ert_rtw/`. Copy the `.c` and `.h` files of the controller (without `ert_main.c`) into `stm32/Core/Src/` and `stm32/Core/Inc/`, and remove `#include "MW_target_hardware_resources.h"` from `solo_reg_hil.h`.

## Reference

Vehicle model, parameters and the three-point estimation method follow: R. Bhandari, S. Patil, R. K. Singh, *Surface prediction and control algorithms for anti-lock brake system*, Transportation Research Part C, 21 (2012) 181–195.

## Author

Jakub Borowiecki
