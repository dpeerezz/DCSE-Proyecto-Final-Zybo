----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date: 11.11.2026 18:36:36
-- Design Name: 
-- Module Name: DetFlanco - Behavioral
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

entity DetFlanco is
    Port (
        clk100 : in  std_logic;
        nRST   : in  std_logic;
        DONE   : in  std_logic;
        enCnt  : out std_logic    
     );
end DetFlanco;

architecture Behavioral of DetFlanco is

    signal done_reg : std_logic := '0'; -- Registro interno para almacenar el estado DONE en el ciclo de reloj anterior

begin

    -- PROCESO SINCRONO Memoriza el valor previo de DONE
    process(clk100, nRST)
    begin
        if(nRST = '0') then
            done_reg <= '0';
        elsif rising_edge(clk100) then -- En cada flanco de subida done_reg toma el valor que entra en DONE(retraso 10ns)
            done_reg <= DONE; -- Copia el estado actual de DONE en el registro
        end if;
    end process;

    -- Ecuacion combinacional de deteccion de Flanco de Subida, ocurre cuando el estado actual es 1 y el anterior es 0
    -- si DONE=1 y done_reg=0 la salida se activa
    -- si ambas son 1 es porque esta recibiendo durante varios pulsos"
    enCnt <= DONE and (not done_reg); 

end Behavioral;
