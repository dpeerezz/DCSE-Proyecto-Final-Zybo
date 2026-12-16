----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date: 11.11.2026 19:15:24
-- Design Name: 
-- Module Name: Counter - Behavioral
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

entity Counter is

    generic(
        addr_width : integer := 14 --14 bits 64384 posiciones
            );
    Port ( 
        clk100  : in std_logic;
        nRST    : in std_logic;
        enCnt   : in std_logic;
        addr_rd : out std_logic_vector(addr_width - 1 downto 0)    
        );
end Counter;

architecture Behavioral of Counter is

    -- Registro de conteo, std_logic_vector no permite operaciones
    -- Al usar la libreria numerica, unsigned: indicamos que trate los 14bits como numero positivo entero
    signal count : unsigned(addr_width - 1 downto 0) := (others => '0');

begin

    -- Proceso Sincrono de conteo de direcciones
    process(clk100, nRST)
    begin
        --Reset asincrono a nivel bajo
        if (nRST = '0') then 
            count <= (others => '0');
        elsif rising_edge (clk100) then
            -- Avance cuando enCnt es '1'
            if (enCnt = '1') then
                count <= count + 1; -- solo suma 1 durante el ciclo de 10ns en el que DetFlanco activa a enCnt
            end if;
        end if;
     end process;
     
      addr_rd <= std_logic_vector(count);   -- Convertimos la señal aritmética a std_logic_vector para que coincida con addr_rd de la RAM

end Behavioral;
