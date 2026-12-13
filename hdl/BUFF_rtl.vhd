--
-- VHDL Architecture FIR_lib.BUFF.rtl
--
-- Created:
--          by - karmu474.student-liu.se (muxen2-115.ad.liu.se)
--          at - 14:04:31 12/04/26
--
-- using Siemens HDL Designer(TM) 2024.1 Built on 24 Jan 2024 at 18:06:06
--
LIBRARY ieee;
USE ieee.std_logic_1164.all;
USE ieee.numeric_std.all;

ENTITY BUFF IS
   PORT( 
      clk        : IN     std_logic;
      read_ptr   : IN     unsigned (9 DOWNTO 0);
      rst        : IN     std_logic;
      wr_en      : IN     std_logic;
      x_in       : IN     std_logic_vector (23 DOWNTO 0);
      data_valid : OUT    std_logic;
      write_ptr  : OUT    unsigned (9 DOWNTO 0);
      x_nk       : OUT    std_logic_vector (23 DOWNTO 0)
   );

-- Declarations

END BUFF ;

--
ARCHITECTURE rtl OF BUFF IS
    constant N : integer := 769; -- number of samples 
    -- type for the RAM is 2d array of the samples (each sample a vector)
    type slv24_array_t is array (integer range <>) of std_logic_vector(23 downto 0);
    signal samples : slv24_array_t(0 to N-1) := (others => (others => '0'));
BEGIN

    -- memory process for M9K RAM (No reset allowed, and fully synch)
    ram : process(clk)
    begin
        if (rising_edge(clk)) then 
            if (wr_en = '1') then -- new sample from codec availible
                samples(to_integer(write_ptr)) <= x_in;
            end if;
            x_nk <= samples(to_integer(read_ptr));
        end if;
    end process;

    -- control process for pointers and reset 
    ctrl : process(clk, rst)
    begin
        if rst = '0' then
            -- reset pointers 
            write_ptr <= (others => '0');
            data_valid <= '0';
        elsif (rising_edge(clk)) then
            -- allowed to write memory 
            data_valid <= wr_en; 
            if (wr_en = '1') then -- new sample from codec availible 
                -- increment write pointer
                write_ptr <= write_ptr + 1;
                if (write_ptr >= N-1) then
                    -- wrap to start once finished
                    write_ptr <= (others => '0');
                end if;
            end if;
        end if;
    end process;

END ARCHITECTURE rtl;

