----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date: 09.11.2026 16:33:10
-- Design Name: 
-- Module Name: tb_mem_RAM - Behavioral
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

entity tb_mem_RAM is
--  Port ( );
end tb_mem_RAM;

architecture sim of tb_mem_RAM is

    -- Memoria de 16384 x 12 bits
    constant d_width    : integer := 12;
    constant addr_width : integer := 14;

    signal clk      : std_logic := '0';
    signal wr_ena   : std_logic := '0';
    signal addr_rd  : std_logic_vector(addr_width-1 downto 0) := (others => '0');
    signal addr_wr  : std_logic_vector(addr_width-1 downto 0) := (others => '0');
    signal data_in  : std_logic_vector(d_width-1 downto 0) := (others => '0');
    signal data_out : std_logic_vector(d_width-1 downto 0);

    constant CLK_PERIOD : time := 10 ns;

begin


uut: entity work.memRAM
        generic map (
            d_width    => d_width,
            addr_width => addr_width
        )
        port map (
            clk      => clk,
            wr_ena   => wr_ena,
            addr_rd  => addr_rd,
            addr_wr  => addr_wr,
            data_in  => data_in,
            data_out => data_out
        );

    -- Generador de reloj a 100 MHz
    clk_process : process
    begin
        clk <= '0';
        wait for CLK_PERIOD / 2; --Espera 5ns en bajo
        clk <= '1';
        wait for CLK_PERIOD / 2; --Espera 5ns en alto
    end process;

    -- Proceso de estímulos que simulan al ARM y al DAC
    stim_proc: process
    begin
        wait for 60 ns; -- espera 60 ns

        -- ESCRITURAS 
        -- Tambien podriamos poner un wr_ena = '1' al principio y cuando terminasemos de escribir ponerlo a cero
        -- Escribir el dato 0xA5A en la dirección 0
        addr_wr <= std_logic_vector(to_unsigned(0, addr_width)); -- RAM guarda x"A5A" en la celda 0
        data_in <= x"A5A"; -- Coloca el valor en el bus datos entrada 
        wr_ena  <= '1'; -- Escribe 
        wait for CLK_PERIOD;    -- Esperamos a flanco de subida, la escritura RAM es sincrona. Si no esperamos al ciclo,
        --70ns                  -- cambiariamos la direccion antes de que el valor llegue a escribirse
        wr_ena  <= '0';

        -- Escribir el dato FFF (valor maximo) en la celda 1
        addr_wr <= std_logic_vector(to_unsigned(1, addr_width)); -- celda 1
        data_in <= x"FFF"; 
        -- Otra manera de escribirlo:
        --data_in<= std_logic_vector(to_unsigned(4095, d_width))ó data_in <= "1111111111111";
        wr_ena  <= '1';
        wait for CLK_PERIOD; --80ns
        wr_ena  <= '0';
        
        --Intentamos escribir un valor que no sea correcto
        addr_wr <= std_logic_vector(to_unsigned(0, addr_width)); -- Apuntamos a la celda 0
        data_in <= x"123"; -- Intentamos escribir un valor invalido, se deberia de mantener x"A5A" guardado antes 
                           -- Al no habilitar escritura no escribe  
        wait for CLK_PERIOD * 2; -- de 80 a 120ns, no escribe nada porque esta deshabilitada la escritura

        wait for 20 ns;


        -- LECTURAS
        -- Leer de la celda 0, de 120ns a 140ns, donde data_out es a5a
        addr_rd <= std_logic_vector(to_unsigned(0, addr_width));
        wait for CLK_PERIOD * 2;

        -- Leer de la celda 1, en 140ns cambiamos el bus y en 145 leemos el valor de la celda 1 y data_out es fff
        addr_rd <= std_logic_vector(to_unsigned(1, addr_width));
        wait for CLK_PERIOD * 2;

        wait;
    end process;

end sim;
