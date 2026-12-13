
-- This file tests simulation with real sinus wave instead of impuls 

LIBRARY ieee;
USE ieee.std_logic_1164.all;
USE ieee.numeric_std.all;
USE std.env.all;

use ieee.math_real.all;

entity FIR_wave_tb is
end entity FIR_wave_tb;

architecture tb of FIR_wave_tb is
    -- stimilus for BUFF
    signal clk      : std_logic := '0';
    signal rst      : std_logic := '0';
    signal wr_en    : std_logic := '0';
    signal x_in     : std_logic_vector(23 downto 0) := (others => '0');

    -- stimulus for LUT 
    -- Test gains: G1 = +6 dB (index 16), G2 = 0 dB (10), G3 = 0 dB (10)
    signal G1    : std_logic_vector(4 downto 0) := std_logic_vector(to_unsigned(16, 5));
    signal G2    : std_logic_vector(4 downto 0) := std_logic_vector(to_unsigned(10, 5));
    signal G3    : std_logic_vector(4 downto 0) := std_logic_vector(to_unsigned(10, 5));

    signal y_l   : std_logic_vector(23 downto 0);

begin

    tb_map : entity work.FIR
        port map(
            y_l => y_l,
            y_r => open,
            clk => clk,
            rst => rst,
            wr_en => wr_en,
            x_l => x_in,
            x_r => x_in,
            G1 => G1,
            G2 => G2,
            G3 => G3,
            G_sel => "00"
        );

    clk <= not clk after 7.7 ns; -- approx 65 MHz 
    
    tb_stim : process
        -- for wave stimuli 
        variable freq       : real := 250.0;
    begin 

        rst <= '0';
        wait until rising_edge(clk);
        wait until rising_edge(clk);
        rst <= '1';

        -- wait for LUT coefficient calc to finish S_CALC (769 cycles + margin)
        for i in 0 to 768 loop
            wait until rising_edge(clk); -- wait for b_coeff to finish S_CALC
        end loop;

        for idx in 0 to 1200 loop

            -- input sine 
            x_in <= std_logic_vector(to_signed(
                    integer(1000000.0 * sin(MATH_2_PI*freq*real(idx) / 48000.0)), 24));

            wr_en <= '1';
            wait until rising_edge(clk);
            wr_en <= '0';

            -- wait until next adc sample (fs=48kHz => (1/fs)/(1/clk) = 1354)
            for i in 0 to 1353 loop
                wait until rising_edge(clk);
            end loop;

        end loop;

        std.env.stop; -- clean stop GHDL (std=08)
    end process;
    
end architecture tb;

