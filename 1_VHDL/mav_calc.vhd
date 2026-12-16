----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date: 11.12.2026 13:13:56
-- Design Name: 
-- Module Name: mav_calc - Behavioral
-- Project Name: 
-- Target Devices: 
-- Tool Versions: 
-- Description: 
-- 
-- Dependencies: 
-- 
-- Revision:
-- Revision 0.01 - File Created
-- Additional Comments:
-- 
----------------------------------------------------------------------------------


library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

-- Uncomment the following library declaration if using
-- arithmetic functions with Signed or Unsigned values
--use IEEE.NUMERIC_STD.ALL;

-- Uncomment the following library declaration if instantiating
-- any Xilinx leaf cells in this code.
--library UNISIM;
--use UNISIM.VComponents.all;
entity mav_calc is
    Port (
        clk100       : in  STD_LOGIC;
        nRST         : in  STD_LOGIC;
        enable       : in  STD_LOGIC;
        sample_in    : in  STD_LOGIC_VECTOR (11 downto 0);
        sample_valid : in  STD_LOGIC;
        mav_out      : out STD_LOGIC_VECTOR (11 downto 0);
        mav_valid    : out STD_LOGIC
    );
end mav_calc;

architecture Behavioral of mav_calc is
    signal acc : unsigned(21 downto 0) := (others => '0'); -- Soporta 1024 * 2048 = 2^21
    signal cnt : integer range 0 to 1023 := 0;
begin
    process(clk100)
        variable v_sample : unsigned(11 downto 0);
        variable v_abs    : unsigned(11 downto 0);
        variable v_sum    : unsigned(21 downto 0);
    begin
        if rising_edge(clk100) then
            if nRST = '0' or enable = '0' then
                acc       <= (others => '0');
                cnt       <= 0;
                mav_out   <= (others => '0');
                mav_valid <= '0';
            else
                if sample_valid = '1' then
                    v_sample := unsigned(sample_in);
                    if v_sample >= to_unsigned(2048, 12) then
                        v_abs := v_sample - to_unsigned(2048, 12);
                    else
                        v_abs := to_unsigned(2048, 12) - v_sample;
                    end if;

                    v_sum := acc + resize(v_abs, 22);

                    if cnt = 1023 then
                        mav_out   <= std_logic_vector(v_sum(21 downto 10)); -- Division exacta entre 1024
                        mav_valid <= '1';
                        acc       <= (others => '0');
                        cnt       <= 0;
                    else
                        acc <= v_sum;
                        cnt <= cnt + 1;
                    end if;
                end if;
            end if;
        end if;
    end process;
end Behavioral;

