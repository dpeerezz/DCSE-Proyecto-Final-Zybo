----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date: 12.11.2026 15:49:50
-- Design Name: 
-- Module Name: TOP_Sistema_DAC - Behavioral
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
--use IEEE.NUMERIC_STD.ALL;

-- Uncomment the following library declaration if instantiating
-- any Xilinx leaf cells in this code.
--library UNISIM;
--use UNISIM.VComponents.all;

entity TOP_Sistema_DAC is
    generic(
        d_width : integer := 12;
        addr_width : integer := 14
        
    );

    Port (
          -- Reloj y reset globales
        clk100  : in  std_logic;
        nRST    : in  std_logic;

        -- Puerto de escritura de la RAM (externo para testbench / futuro ARM)
        wr_ena    : in  std_logic;
        addr_wr   : in  std_logic_vector(addr_width - 1 downto 0);
        data_in   : in  std_logic_vector(d_width - 1 downto 0);
        axi_start : in  std_logic;

        -- Bus SPI hacia el Pmod DA2
        nSYNC   : out std_logic;
        D1      : out std_logic;
        clkDiv    : out std_logic  
     );
end TOP_Sistema_DAC;

architecture structural of TOP_Sistema_DAC is

    -- Cables internos entre los bloques 
    signal s_addr_rd  : std_logic_vector(addr_width - 1 downto 0);
    signal s_data_out : std_logic_vector(d_width - 1 downto 0);
    signal s_start    : std_logic;
    signal s_start_or : std_logic;
    signal s_done     : std_logic;

begin

    -- Puerta OR para arranque inicial desde AXI-Lite
    s_start_or <= s_start or axi_start;

    -- Controlador de Direcciones (AddrCtrl_wrapper)
    u_AddrCtrl: entity work.AddrCtrl_wrapper
        port map (
            clk100  => clk100,
            nRST    => nRST,
            DONE    => s_done,
            START   => s_start,
            addr_rd => s_addr_rd
        );

    -- Memoria RAM de Doble Puerto (memRAM)
    u_memRAM: entity work.memRAM
        generic map (
            d_width    => d_width,
            addr_width => addr_width
        )
        port map (
            clk      => clk100,
            wr_ena   => wr_ena,
            addr_rd  => s_addr_rd,
            addr_wr  => addr_wr,
            data_in  => data_in,
            data_out => s_data_out
        );

    -- Controlador SPI del DAC (DAC_controller_wrapper)
    u_DAC_controller: entity work.DAC_controller_wrapper
        port map (
            clk100 => clk100,
            nRST   => nRST,
            START  => s_start_or,
            DATA1  => s_data_out,
            DONE   => s_done,
            nSYNC  => nSYNC,
            D1     => D1,
            clkDiv => clkDiv
        );

end structural;