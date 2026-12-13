Try out this simulation and play around with the different gain values if you want.

## Notes

The original `sim_test.py` is the first version, which only uses floating point.

`G1`, `G2`, and `G3` define the gain on each band in a linear scale, where:
* `3.16` = 10 dB
* `0.316` = -10 dB

Define $G = 10^{x/20}$, where $x$ is the gain in dB you want to test.

> [!NOTE]
> This is voltage gain, not power. The cutoff is defined at -6 dB.

This is an EQ for 3 bands; more can be added later but will not be implemented here

