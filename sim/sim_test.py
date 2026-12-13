#!/usr/bin/env python3

"""
This simulation test designs two LP filters to test 3-band EQ
"""

import numpy as np
from scipy import signal            # to test custom function with firwin
import matplotlib.pyplot as plt

fs = 48000
N = 513  # odd tap count
N = int((N-1)*1.5 + 1) # for Blackman window 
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
    # compute window w[k]
    ## for Hamming
    # w = [(0.54 - 0.46*np.cos(2*np.pi*i/(N-1))) for i in k]
    ## for Blackman
    w = [(0.42 - 0.5*np.cos(2*np.pi*i/(N-1)) + 0.08*np.cos(4*np.pi*i/(N-1))) for i in k]
    # multiply ideal * w, then normalize so the sum equals 1.0
    h = [h_ideal[i]*w[i] for i in k]
    sum_norm = np.sum(h)
    h = [h[i]/sum_norm for i in k]
    return np.array(h)

# --- 1. Design base filters & verify ---
# generate lp_500 and lp_4000 using make_lowpass()
h_total_lp500  = make_lowpass(500, fs, N)
h_total_lp4000 = make_lowpass(4000, fs, N)
# compare lp_500 against firwin(N, 500, fs=fs) (check max difference)
# compare by check the largest tap-by-tap mismatch across entire filter
h_firwin_lp500 = signal.firwin(N, 500, fs=fs, window='blackman')
cmp = np.max(np.abs(h_total_lp500 - h_firwin_lp500))
print("largest tap-by-tap mismatch: ", cmp)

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
G1 = 1 
G2 = 2
G3 = 1
h_bass = G1 * h_bass
h_mid = G2 * h_mid
h_treble = G3 * h_treble
h_total = h_bass + h_mid + h_treble

# --- 3. Plot frequency response ---
# compute magnitude and frequency axis 
y = np.abs(np.fft.rfft(h_total, n=8192))
x = np.fft.rfftfreq(8192, d=1/fs)
# plot frequency vs. magnitude with 
plt.plot(x, y, label=None)
plt.xlim(0, fs/2)
plt.xlabel("freq")
plt.ylabel("mag")
plt.grid(True)
plt.show()

