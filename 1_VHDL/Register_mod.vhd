----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date: 11.11.2026 19:32:59
-- Design Name: 
-- Module Name: Register_mod - Behavioral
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

entity Register_mod is
    Port (
        clk100 : in std_logic;
        nRST   : in std_logic;
        enCnt  : in std_logic;
        START  : out std_logic
     );
end Register_mod;

architecture Behavioral of Register_mod is

    -- Registro de desplazamiento de 9 bits (9 x 10 ns = 90 ns): alarga START por
    -- encima del periodo de clkDiv (80 ns) para asegurar que la FSM del DAC
    -- capture el disparo en un flanco de subida de clkDiv sin perder el pulso.

    -- Tren de 9 biestables (9 ciclos x 10 ns = 90 ns)
    signal pulso_sr : std_logic_vector(8 downto 0) := (others => '0');

begin
        -- Proceso sincrono, registra el pulso enCnt para generar START
        process(clk100, nRST)
        begin
            if (nRST = '0') then
                pulso_sr <= (others => '0');   -- La salida se fuerza a 0 para evitar disparos falsos del DAC al arrancar
            elsif rising_edge(clk100) then
                --START <= enCnt; -- en cada flanco de subida, la salida START toma el valor presente en la entrada enCnt
                -- Desplaza a la izquierda y mete enCnt por la derecha
            pulso_sr <= pulso_sr(7 downto 0) & enCnt; 
            end if;
        end process;    
        
        -- START está a '1' mientras el pulso siga dentro de alguno de los 9 biestables
    START <= '0' when pulso_sr = "000000000" else '1';
end Behavioral;
