--
-- VHDL Architecture FIR_lib.MAC.rtl
--
-- Created:
--          by - karmu474.student-liu.se (muxen1-104.ad.liu.se)
--          at - 11:44:42 12/01/26
--
-- using Siemens HDL Designer(TM) 2024.1 Built on 24 Jan 2024 at 18:06:06
--
LIBRARY ieee;
USE ieee.std_logic_1164.all;
USE ieee.numeric_std.all;

ENTITY MAC IS
   PORT(
      b_total_k     : IN     std_logic_vector (17 DOWNTO 0);
      clk           : IN     std_logic;
      data_valid_xl : IN     std_logic;
      data_valid_xr : IN     std_logic;
      rst           : IN     std_logic;
      write_ptr_xl  : IN     unsigned (9 DOWNTO 0);
      write_ptr_xr  : IN     unsigned (9 DOWNTO 0);
      xl_nk         : IN     std_logic_vector (23 DOWNTO 0);
      xr_nk         : IN     std_logic_vector (23 DOWNTO 0);
      k             : OUT    unsigned (9 DOWNTO 0);
      read_ptr      : OUT    unsigned (9 DOWNTO 0);
      y_l           : OUT    std_logic_vector (23 DOWNTO 0);
      y_r           : OUT    std_logic_vector (23 DOWNTO 0);
      busy          : IN     std_logic
   );

-- Declarations

END MAC ;

--
ARCHITECTURE rtl OF MAC IS
   
    -- FSM for the MAC (multiply-add-accumulate)
    type state_t is (S_IDLE, S_PRIME, S_MAC, S_DONE);
    signal state : state_t := S_IDLE;
    constant N : integer := 769; -- number of taps
   
BEGIN

    fsm_mac : process(clk, rst) is
        -- for simpler multiplication have intermediate signed values
        variable bk_conv    : signed(17 downto 0) := (others => '0');
        variable xl_conv    : signed(23 downto 0) := (others => '0');
        variable xr_conv    : signed(23 downto 0) := (others => '0');
        -- 18*24 = 42 bit product, with 769 additions
        -- with log2(769) = 10 bits guard bits
        -- total 52 bits needed to not get overflow on summation
        variable acc_l      : signed(52 downto 0);
        variable acc_r      : signed(52 downto 0);
        -- temporary variables for analyzing saturation
        variable shifted_l  : signed(52 downto 0);
        variable shifted_r  : signed(52 downto 0);

    begin
        if (rst = '0') then
            read_ptr    <= (others => '0');
            k           <= (others => '0');
            y_r         <= (others => '0');
            y_l         <= (others => '0');
            state       <= S_IDLE;

        elsif (rising_edge(clk)) then

            case state is

                when S_IDLE =>

                    if ((data_valid_xl = '1' OR data_valid_xr = '1') and busy = '0') then
                        state <= S_PRIME;
                    end if;

                    k       <= (others => '0');
                    acc_l   := (others => '0');
                    acc_r   := (others => '0');

                    -- NOTE :
                    -- Assuming synchronized left/right samples from DSP mode codec (write_ptr_xl = write_ptr_xr)

                    -- wrap read_ptr if already wrote to final index position in ring buffer
                    if (write_ptr_xl = 0) then read_ptr <= to_unsigned(N-1, 10);
                    else                    read_ptr <= write_ptr_xl - 1;
                    end if;

                when S_PRIME =>

                    -- NOTE :
                    -- ..1 edge delay between updating k/read_ptr and getting sample/coeffcient...
                    -- ...so k and read_ptr repesent the next iteration values...
                    -- ...and b_total_k and xl_nk/xr_nk represent current iteration values.

                    state <= S_MAC;
                    k <= k + 1;
                    if (read_ptr = 0) then  read_ptr <= to_unsigned(N-1, 10);
                    else                    read_ptr <= read_ptr - 1;
                    end if;

                when S_MAC =>

                    -- NOTE :
                    -- ..read_ptr starts from current address and goes up in index until it
                    -- ..wraps back around since the samples are stored in acending index order
                    -- ..as a ring buffer.
                    -- ..Equation the MAC is processing: y[n] = sum_k^N (b_k * x[n-k])

                    -- convert coeffcient(k) and sample(k) to signed for multiplication
                    bk_conv := signed(b_total_k);
                    xl_conv := signed(xl_nk);
                    xr_conv := signed(xr_nk);

                    -- multply and add the result (accumultes)
                    acc_l := acc_l + (bk_conv * xl_conv);
                    acc_r := acc_r + (bk_conv * xr_conv);

                    -- check if we need to wrap the read_ptr
                    if (read_ptr = 0) then
                        read_ptr <= to_unsigned(N-1, 10);
                    else
                        read_ptr <= read_ptr - 1;
                    end if;

                    if (k = 0) then
                        state <= S_DONE;        -- just finished tap 768
                    elsif (k = N-1) then
                        k <= (others => '0');   -- final tap 768 is being read now
                    else
                        k <= k + 1;             -- inrement tap counter
                    end if;

                when S_DONE =>

                    -- shifting the accumilated value with 15 (removing the fixed point)
                    shifted_l := shift_right(acc_l, 15);
                    shifted_r := shift_right(acc_r, 15);

                    -- the boosted value can be saturated, clamp before resizing to 24 bit output
                    -- done with comparing with +-2^23 (max/min of 24 bit signed value)
                    if (shifted_l > 8388607) then
                        y_l <= std_logic_vector(to_signed(8388607, 24));
                    elsif (shifted_l < -8388608) then
                        y_l <= std_logic_vector(to_signed(-8388608, 24));
                    else
                        y_l <= std_logic_vector(resize(shifted_l, 24));
                    end if;

                    if (shifted_r > 8388607) then
                        y_r <= std_logic_vector(to_signed(8388607, 24));
                    elsif (shifted_r < -8388608) then
                        y_r <= std_logic_vector(to_signed(-8388608, 24));
                    else
                        y_r <= std_logic_vector(resize(shifted_r, 24));
                    end if;

                    state <= S_IDLE;
           
            end case;

        end if;
    end process;

END ARCHITECTURE rtl;
