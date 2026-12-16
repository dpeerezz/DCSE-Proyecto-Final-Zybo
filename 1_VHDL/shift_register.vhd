----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date: 10.11.2026 17:42:40
-- Design Name: 
-- Module Name: shift_register - Behavioral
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

-- Uncomment the following library declaration if using
-- arithmetic functions with Signed or Unsigned values
use IEEE.NUMERIC_STD.ALL;

-- Uncomment the following library declaration if instantiating
-- any Xilinx leaf cells in this code.
--library UNISIM;
--use UNISIM.VComponents.all;

entity shift_register is
    Port (
        clkDiv   : in  std_logic;
        DATA1    : in  std_logic_vector(11 downto 0);
        LoadData : in  std_logic;
        enShift  : in  std_logic;
        D1       : out std_logic       
     );
end shift_register;

architecture logic of shift_register is

signal shift_reg : std_logic_vector(15 downto 0) := (others => '0'); -- Aqui se guardan los valores de DATA1

begin

    process(clkDiv)
    begin
        if rising_edge(clkDiv) then
            if (LoadData = '1') then
                shift_reg <= "0000" & DATA1; -- 0000DATA1 (junto)
            elsif (enShift ='1') then
                shift_reg <= shift_reg (14 downto 0 ) & '0';
            end if;
        end if;
     end process;
     
     D1 <= shift_reg(15);    


end logic;
