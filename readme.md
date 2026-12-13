# FIR Core

<p align="center"><em>
Real-Time 3-Band Stereo FIR Audio Equalizer on 
Cyclone IV FPGA (DE2-115 development board). 
Part of a larger project in a project course.
Includes a user interface for band selection, 
setting gain levels, a visualization dashboard on a VGA screen,
and equalized sound played through stereo speakers.
</em></p>

<p align="center">
<img src="images/equalizer-static.jpg" width="600" />
</p>

## Architecture

<p align="center">
<img src="images/HDL-block.png" width="1200"/>
</p>

Summary specs for the FIR:
- 769 taps using a Blackman window function
- Q3.15 fixed-point arithmetic
- \>40% cycle headroom at 65 MHz PLL clock source
- M9K circular buffers for ADC samples (rst only affects pointers)

## Verification

This section describes how to run the Python simulation and the hardware testbenches.

### Python simulation for coefficient extraction and filter plot

**Prerequisite:** Python 3.12+

> More information about the files and parameters can be found in the `sim/` folder.

First, create a virtual environment in the folder where this code is placed and 
activate it:

```bash
cd sim/
python3 -m venv .venv
source .venv/bin/activate
```

Install the dependencies from the requirements file:

```bash
pip3 install -r requirements.txt
```

Finally, run with:

```bash
python3 quant_sim_test.py
```

**Python simulation output filter**

<p align="center">
<img src="images/py_sim_plt.png" alt="Python simulation filter with only G1=10dB on low pass (400)" width="1200" />
</p>

G1=10dB, G2=G3=0dB

### VHDL testbenches

**Prerequisites:** GHDL, and for the wave testbench, either GTKWave or ModelSim/QuestaSim.

There are two testbenches included in the `hdl/` folder. The file `FIR_tb.vhd` was the first one implemented to verify the bit-exact output and ensure all taps were calculated correctly. The second file, `FIR_wave_tb.vhd`, uses a sine wave to show the transient response of the wave. The transient can be analyzed using either GTKWave or ModelSim/QuestaSim.

Running either testbench follows a similar flow. 
The following examples show how to run the testbenches via command line (uses Linux, Debian Bookworm):

Running `FIR_tb.vhd`:

```bash
cd hdl/
ghdl -a --std=08 BUFF_rtl.vhd LUT_rtl.vhd MAC_rtl.vhd fir_struct.vhd FIR_tb.vhd FIR_wave_tb.vhd 
ghdl -e --std=08 FIR_tb
ghdl -r --std=08 FIR_tb
```

To run the `FIR_wave_tb.vhd` testbench, after the `ghdl -a` command, run:

```bash
ghdl -e --std=08 FIR_wave_tb
ghdl -r --std=08 FIR_wave_tb --wave=wave.ghw
gtkwave wave.ghw
```

**GTKWave output**

<p align="center">
<img src="images/gtkwave-output.png" alt="GTKWave with gain of 2 times" />
</p>


## Results

**[Watch the Demo Video on YouTube](https://youtu.be/M4nvjimwXeI?si=PgIcXAiNZJvV3Qw7)**


