----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date: 10.11.2026 15:53:43
-- Design Name: 
-- Module Name: Prescaler_DAC - Behavioral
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

entity Prescaler_DAC is
    Port ( 
        clk100 : in std_logic;
        nRST   : in std_logic;
        clkDiv : out std_logic
          );
end Prescaler_DAC;

architecture logic of Prescaler_DAC is

    -- Divisor de frecuencia de 100 MHz a 12.5MHz (equivalente a 8 ciclos, 50% DC 0-4)
    signal count   : integer range 0 to 3:= 0; 
    signal clk_reg : std_logic := '0';

begin

    process(clk100,nRST) -- Proceso que cambia 
    begin
        if(nRST = '0') then  -- Resetea 
            count <= 0;
            clk_reg <= '0';
        elsif rising_edge (clk100) then --Reset desactivado 
            if(count = 3) then -- Cada 4 ciclos
               count <= 0;
               clk_reg <= not clk_reg;
            else 
               count  <= count + 1; 
            end if;
         end if;
      end process;
      clkDiv <=clk_reg; -- Asigna el estado del registro interno al puerto físic de salida del modulo
               
end logic;
