----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date: 18.11.2026 12:37:51
-- Design Name: 
-- Module Name: tb_Sistema_DAC - Behavioral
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

entity tb_Sistema_DAC is
--  Port ( );
end tb_Sistema_DAC;

architecture sim of tb_Sistema_DAC is

    constant d_width    : integer := 12;
    constant addr_width : integer := 14;
    constant CLK_PERIOD : time    := 10 ns; -- 100 MHz

    -- Entradas al sistema
    signal clk100  : std_logic := '0';
    signal nRST    : std_logic := '0';
    signal wr_ena  : std_logic := '0';
    signal addr_wr : std_logic_vector(addr_width - 1 downto 0) := (others => '0');
    signal data_in : std_logic_vector(d_width - 1 downto 0) := (others => '0');

    -- Salidas SPI del DAC
    signal nSYNC : std_logic;
    signal D1    : std_logic;
    signal clkDiv  : std_logic;

begin

    -- Instancia del sistema completo integrado
    uut: entity work.Top_sistema_DAC
        generic map (
            d_width    => d_width,
            addr_width => addr_width
        )
        port map (
            clk100  => clk100,
            nRST    => nRST,
            wr_ena  => wr_ena,
            addr_wr => addr_wr,
            data_in => data_in,
            nSYNC   => nSYNC,
            D1      => D1,
            clkDiv  => clkDiv
        );
        
    -- Generador de reloj a 100 MHz
    clk_process : process
    begin
        clk100 <= '0';
        wait for CLK_PERIOD / 2;
        clk100 <= '1';
        wait for CLK_PERIOD / 2;
    end process;

        -- Proceso de estímulos: Carga de RAM + Reproducción autónoma
    stim_proc : process
    begin
        ---------------------------------------------------------------------
        -- FASE 1: Sistema en Reset mientras cargamos 4 muestras en la RAM
        ---------------------------------------------------------------------
        nRST   <= '0';
        wr_ena <= '1';
        wait for 20 ns;

        -- Dirección 0 -> 0xA5A (1010 0101 1010 en binario, ideal para ver en D1)
        addr_wr <= std_logic_vector(to_unsigned(0, addr_width));
        data_in <= x"A5A";
        wait for CLK_PERIOD;

        -- Dirección 1 -> 0xFFF (1111 1111 1111, valor máximo)
        addr_wr <= std_logic_vector(to_unsigned(1, addr_width));
        data_in <= x"FFF";
        wait for CLK_PERIOD;

        -- Dirección 2 -> 0x123 (0001 0010 0011)
        addr_wr <= std_logic_vector(to_unsigned(2, addr_width));
        data_in <= x"123";
        wait for CLK_PERIOD;

        -- Dirección 3 -> 0x800 (1000 0000 0000, mitad de escala)
        addr_wr <= std_logic_vector(to_unsigned(3, addr_width));
        data_in <= x"800";
        wait for CLK_PERIOD;

        wr_ena <= '0';
        wait for 30 ns;

        ---------------------------------------------------------------------
        -- FASE 2: Liberamos Reset -> Comienza la transmisión autónoma
        ---------------------------------------------------------------------
        nRST <= '1';

        -- Dejamos correr el sistema solo durante varios microsegundos
        wait;
    end process;

end sim;
