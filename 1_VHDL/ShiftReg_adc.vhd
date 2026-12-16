----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date: 01.12.2026 16:33:07
-- Design Name: 
-- Module Name: ShiftReg_adc - Behavioral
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

entity ShiftReg_adc is
    Port (
        clk100 : in STD_LOGIC; -- Reloj principal de 100 MHz
        nRST : in STD_LOGIC; -- Reset activo a nivel bajo
        SDATA : in STD_LOGIC; -- Entrada serie de datos desde Pmod AD1
        shift_en : in STD_LOGIC; -- Conectado a sample_tick
        latch_en : in STD_LOGIC; -- Conectado a DRDY
        data_out : out STD_LOGIC_VECTOR (11 downto 0) -- Muestra final de 12 bits
    );
end ShiftReg_adc;

architecture Behavioral of ShiftReg_adc is
    signal shift_reg : STD_LOGIC_VECTOR (15 downto 0) := (others => '0'); -- Trama completa de 16 bits
begin
    process(clk100)
    begin
        if rising_edge(clk100) then
            if nRST = '0' then
                shift_reg <= (others => '0');
                data_out <= (others => '0');
            else
                if shift_en = '1' then
                    shift_reg <= shift_reg(14 downto 0) & SDATA; -- Desplaza e introduce bit nuevo
                end if;

                if latch_en = '1' then
                    data_out <= shift_reg(12 downto 1); -- Guarda los 12 bits validos (DB11..DB0)
                end if;
            end if;
        end if;
    end process;
end Behavioral;