----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date: 11.11.2026 19:57:39
-- Design Name: 
-- Module Name: tb_addrCtrl - Behavioral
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

entity tb_addrCtrl is
--  Port ( );
end tb_addrCtrl;

architecture sim of tb_addrCtrl is

    constant ADDR_WIDTH : integer := 14;
    constant CLK_PERIOD : time    := 10 ns; 

    -- Señales de entrada
    signal clk100 : std_logic := '0';
    signal nRST   : std_logic := '0';
    signal DONE   : std_logic := '0';

    -- Señales de salida
    signal START   : std_logic;
    signal addr_rd : std_logic_vector(ADDR_WIDTH - 1 downto 0);

begin

    -- modulo top AddrCtrl
    uut: entity work.AddrCtrl_wrapper
        port map(
            clk100  => clk100,
            nRST    => nRST,
            DONE    => DONE,
            START   => START,
            addr_rd => addr_rd
            );
            
     clk_process : process
     begin
        -- Generamos reloj a 10ns, 5! y 5¡
        clk100 <= '0';
        wait for CLK_PERIOD / 2;
        clk100 <= '1';
        wait for CLK_PERIOD / 2;
        
        end process;
               
        -- Sucesos       
        stim_proc : process
        begin 
            -- Reset
            nRST <= '0';
            DONE <= '0';
            wait for 30 ns;
            
            nRST <= '1';
            wait for 20 ns;
            
            -- Primer fin transmision del DAC
            DONE <= '1';
            wait for 40 ns; -- DONE permanece en 1 durante 4 ciclos
            DONE <= '0';
            wait for 50 ns;
            
            -- Segundo fin transmision del DAC
            DONE <= '1';
            wait for 40 ns;
            DONE <= '0';
            wait for 50 ns;
            
            -- tercer fin de transmision del DAC
            DONE <= '1';
            wait for 40 ns; 
            DONE <= '0';
            wait for 50 ns;
            
            wait; -- Para que no se convierta en bucle    
        end process;
        

end sim;