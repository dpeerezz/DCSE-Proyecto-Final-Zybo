----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date: 1.12.2026 12:51:16
-- Design Name: 
-- Module Name: tb_adc_controller - Behavioral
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

entity tb_adc_controller is
end tb_adc_controller;

architecture Behavioral of tb_adc_controller is
    component adc_bd_wrapper is
        port (
            CS : out STD_LOGIC;
            DRDY : out STD_LOGIC;
            SCLK : out STD_LOGIC;
            SDATA : in STD_LOGIC;
            START : in STD_LOGIC;
            clk100 : in STD_LOGIC;
            data_out : out STD_LOGIC_VECTOR (11 downto 0);
            nRST : in STD_LOGIC
        );
    end component;

    signal clk100 : STD_LOGIC := '0';
    signal nRST : STD_LOGIC := '0';
    signal START : STD_LOGIC := '0';
    signal SDATA : STD_LOGIC := '0';
    signal CS : STD_LOGIC;
    signal SCLK : STD_LOGIC;
    signal DRDY : STD_LOGIC;
    signal data_out : STD_LOGIC_VECTOR (11 downto 0);

    constant TEST_FRAME : STD_LOGIC_VECTOR(15 downto 0) := "0000101001011100"; -- 4 ceros + 0xA5C
begin
    UUT : adc_bd_wrapper
        port map (
            CS => CS,
            DRDY => DRDY,
            SCLK => SCLK,
            SDATA => SDATA,
            START => START,
            clk100 => clk100,
            data_out => data_out,
            nRST => nRST
        );

    clk100 <= not clk100 after 5 ns; -- Reloj de 100 MHz

    -- Emula el envio serie real del Pmod AD1 (AD7476A):
    -- El bit 15 (1er cero) sale al bajar CS y los bits 14..0 salen en cada flanco de bajada de SCLK
    process(CS, SCLK)
        variable bit_idx : integer range -1 to 15 := 15;
    begin
        if CS = '1' then
            bit_idx := 15;
            SDATA <= '0';
        elsif falling_edge(CS) then
            SDATA <= TEST_FRAME(15) after 2 ns;
            bit_idx := 14;
        elsif falling_edge(SCLK) then
            if bit_idx >= 0 then
                SDATA <= TEST_FRAME(bit_idx) after 2 ns;
                bit_idx := bit_idx - 1;
            else
                SDATA <= '0' after 2 ns;
            end if;
        end if;
    end process;

    -- Secuencia de estimulos
    stim_proc : process
    begin
        nRST <= '0';
        wait for 50 ns;
        nRST <= '1';
        wait for 40 ns;

        START <= '1';
        wait for 10 ns;
        START <= '0';

        wait until DRDY = '1';
        wait for 100 ns;

        assert data_out = x"A5C"
            report "ERROR: El dato capturado no coincide con 0xA5C"
            severity error;

        report "EXITO: Simulacion Hito 1 superada. Dato = 0xA5C"
            severity note;
        wait;
    end process;
end Behavioral;