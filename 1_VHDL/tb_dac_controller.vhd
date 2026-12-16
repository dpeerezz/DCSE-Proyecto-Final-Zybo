----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date: 11.11.2026 11:29:25
-- Design Name: 
-- Module Name: tb_dac_controller - Behavioral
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

entity tb_dac_controller is
--  Port ( ); No tenemos pines externos porque el tb genera señales internas en el simulador 
end tb_dac_controller;

architecture sim of tb_dac_controller is

    -- En la parte de la estructura declaramos las señales locales
    -- SEÑALES DE ENTRADA PARA EL UTT
    -- Asignamos a un valor inicial porque si no toma el valor de U. Si le reloj empieza en U, no detectara flancos de subida 
    signal clk100 : std_logic := '0';
    signal nRST : std_logic := '0';
    signal START : std_logic := '0';
    signal DATA1 : std_logic_vector(11 downto 0) := (others => '0');
    
    -- SEÑALES DE SALIDA DEL UUT
    signal DONE : std_logic ;
    signal nSYNC :std_logic; -- cuando cae a '0' le indica al chip DAC que se abre la transmision SPI, 
            --cuando recibe el 1 del START, y cuando almacena los 16bits sube a 1
            --cuando sube a 1 : el CHIP DAC coge los 16bits y los convierte a voltaje analogico
    signal D1 : std_logic;
    signal CLK_OUT : std_logic;
    
    -- Constante de tiempo para el reloj de 100MHz  F = 1/T como F=100Mhz, el timepo sera 10ns
    constant CLK_PERIOD : time := 10ns;
     
begin

    -- Conectamos las señales locales con los puertos fisicos mediante un port map
    
    uut: entity work.DAC_controller_wrapper
        port map(
        -- IZQ: puerto del wrapper // DER: señal del testbench 
            clk100 => clk100,
            nRST => nRST,
            START => START,
            DATA1 => DATA1,
            DONE => DONE,
            nSYNC => nSYNC,
            D1 => D1,
            clkDiv => CLK_OUT -- A la salida del DAC Controller es CLK_OUT pero esta conectada a clkDiv
            );
            
     -- Proceso de oscilacion, cambiando entre 0 y 1 cada 5ns       
     clk_process : process
     begin
        clk100 <= '0';
        wait for CLK_PERIOD / 2;
        clk100 <= '1';
        wait for CLK_PERIOD / 2;
     end process;
     
     -- PROCESO DE PRUEBAS, genera estimulos       
     stim_proc: process
     begin
        -- Reset inicial 
        nRST <= '0';
        START <= '0';
        DATA1 <= x"F00"; -- Equivale a 111100000000 -> 0000 111100000000 (los primeros 4 ceros son del shift_controller para completar los 16bits)
        wait for 50ns; -- Esperamos a que se estabilice el sistema del RESET
        
        --Liberar el Reset
        nRST <= '1';
        wait for 50ns; -- Esperamos a que IDLE este listo
        
        -- Primera transmision (DATO = x"F00")
        START <= '1';
        wait for CLK_PERIOD * 8;
        START <= '0';
        
        -- Esperamos a que envie los 16 bits a 12,5MHz (80ns por bit, en total 1280ns) ponemos unos 1400ns
        wait for 1400ns;
        
        -- Segunda transmisioncon de otro valor 
        DATA1 <= x"800";
        wait for 50ns;
        START <= '1';
        wait for CLK_PERIOD * 8;
        START <= '0';      

        wait for 1400ns;
        wait; -- Frena el proceso para que no vuelva a repetirse
    end process;

end sim;
