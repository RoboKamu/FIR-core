#!/usr/bin/env python3

"""
This file uses the same floating point filter but adds quantization
to fit the FPGA hardware (fixed point 18X18 multipliers)

ADC channels data: 24 bits
coefficents: 18 bits (decimals to fixed point)
Syntehsis: perfroms 18X18 followed by 18X6

floating sim file: two LP filters to test 3-band EQ
"""

import numpy as np
import matplotlib.pyplot as plt

fs = 48000
N = 513  # odd tap count
N = int((N-1)*1.5 + 1) # for Blackman window (needs 1.5 times more taps than previous hamming)
print("N=", N)

def make_lowpass(fc, fs, N):
    # compute normalized cutoff f_norm
    f_norm = fc/fs
    # create index array k (0..N-1) and centered array m
    k = np.arange(0, N)
    # compute ideal sinc (handling the m == 0 center tap safely)
    M = int((N-1)/2)
    m = [(i-M) for i in k]
    # note: numpy returns sin(pi*x)/(pi*x) = 1 for x=0
    h_ideal = [(np.sinc(2*f_norm*i)) for i in m]
    # compute window w[k] (Blackman window)
    w = [(0.42 - 0.5*np.cos(2*np.pi*i/(N-1)) + 0.08*np.cos(4*np.pi*i/(N-1))) for i in k]
    # multiply ideal * w, then normalize so the sum equals 1.0
    h = [h_ideal[i]*w[i] for i in k]
    sum_norm = np.sum(h)
    h = [h[i]/sum_norm for i in k]
    return np.array(h)

# --- 1. Design base filters ---
h_total_lp500  = make_lowpass(500, fs, N)
h_total_lp4000 = make_lowpass(4000, fs, N)

# --- 2. Build 3-band EQ ---
# create all_pass array (zeros with 1.0 at the center tap)
h_all_pass = np.zeros(N)
M = int((N-1)/2)
h_all_pass[M] = 1

# compute h_bass, h_mid, h_treble using subtraction
h_bass = np.array(h_total_lp500)
h_mid = np.array([h_total_lp4000[i] - h_bass[i] for i in range(len(h_bass))])
h_treble = np.array([h_all_pass[i] - h_mid[i] - h_bass[i] for i in range(len(h_mid))])
# choose gains (G1, G2, G3) and combine into h_total
G1 = 3.16   # represents +10 dB 
G2 = 0
G3 = 0
h_bass = G1 * h_bass
h_mid = G2 * h_mid
h_treble = G3 * h_treble
h_total = h_bass + h_mid + h_treble
print("normal \n", h_total)

# --- Quantization step ---
""" Shifting calc
We need to represent +- 10dBV = [+3.16, 0.316]
All band gains max => G1=G2=G3=3 => Gb1 + G(b2-b1) + G(all_pass-b2) = G*all_pass
Motivation for Q3.15 representation:
    integer_bits = 1 sign + 2 bits = 3 bits
    fractional_bits = multiplier_bits - integer_bits = 18-3= 15 bits
    => Now Q3.15 format
    3 << 15 = 98304 < 131071 (signed 18 max)
    3.16 => 103550
    -3 << 15 = -98304 > -131072 (singed 18 min)

    integer resolution (step between 0 and 1 in fixed HW):
    1 >> 15 = 3.0518e-05
    => any coefficients less than half of this value round to zero
"""

h_quant = h_total * (2**15)
h_quant = np.round(h_quant).astype(int)
print("taps (quant) \n", h_quant)
print("max quant: ", max(h_quant), "\n")
print("non-zero taps:", np.count_nonzero(h_quant))


# --- 3. Plot frequency response ---
# compute magnitude and frequency axis 
y_n = np.abs(np.fft.rfft(h_total, n=8192))
y_n = 20*np.log10(y_n+1e-12)    
x = np.fft.rfftfreq(8192, d=1/fs)
# convert y to dB instead of linear to view quantization error
y_q = np.abs(np.fft.rfft((h_quant/(2**15)), n=8192))
y_q = 20*np.log10(y_q+1e-12)
plt.ylim(-120, 10)
# plot frequency vs. magnitude with plt.plot() and plt.show()
plt.plot(x, y_n, label="h_total plot")
plt.plot(x, y_q, label="h_quant plot")
plt.legend()
plt.xlim(0, fs/2)
plt.xlabel("freq")
plt.ylabel("mag [dB]")
plt.grid(True)
plt.show()

