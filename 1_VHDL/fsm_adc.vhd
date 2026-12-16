----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date: 01.12.2026 16:33:07
-- Design Name: 
-- Module Name: fsm_adc - Behavioral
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

entity fsm_adc is
    Port (
        clk100 : in STD_LOGIC;
        nRST : in STD_LOGIC;
        START : in STD_LOGIC;
        sample_tick : in STD_LOGIC;
        CS : out STD_LOGIC;
        sclk_en : out STD_LOGIC;
        DRDY : out STD_LOGIC);
end fsm_adc;

architecture Behavioral of fsm_adc is
    type state_type is (HOLD, FPORCH, SHIFTING, BPORCH);
    signal state : state_type := HOLD;
    signal cnt_wait : integer range 0 to 3 := 0;
    signal cnt_bits : integer range 0 to 15 := 0;
begin
    process(clk100)
    begin
        if rising_edge(clk100) then
            if nRST = '0' then
                state <= HOLD;
                cnt_wait <= 0;
                cnt_bits <= 0;
            else
                case state is
                    when HOLD =>
                        cnt_wait <= 0;
                        cnt_bits <= 0;
                        if START = '1' then
                            state <= FPORCH;
                        end if;
                    
                    when FPORCH =>
                        if cnt_wait = 3 then
                            cnt_wait <= 0;
                            state <= SHIFTING;
                        else
                            cnt_wait <= cnt_wait + 1;
                        end if;
                        
                    when SHIFTING =>
                        if sample_tick = '1' then
                            if cnt_bits = 15 then
                                cnt_bits <= 0;
                                cnt_wait <= 1;
                                state <= BPORCH;
                            else 
                                cnt_bits <= cnt_bits + 1;
                            end if;
                        end if;
                            
                    when BPORCH =>
                        if cnt_wait = 1 then
                            cnt_wait <= 0;
                            state <= HOLD;
                        else
                            cnt_wait <= cnt_wait + 1;
                        end if;
                    end case;
                end if;
            end if;
        end process;                        
                    
CS <= '1' when state = HOLD else '0';
sclk_en <= '1' when state = SHIFTING else '0';                  
DRDY <= '1' when state = BPORCH else '0';
end Behavioral;
