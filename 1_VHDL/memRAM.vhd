----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date: 09.11.2026 16:25:42
-- Design Name: 
-- Module Name: memRAM - Behavioral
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

entity memRAM is
--  Port ( );
    generic (
        d_width    : integer := 12;  -- Ancho de palabra de 12 bits para el DAC Pmod DA2
        addr_width : integer := 14   -- 14 bits para 16384 muestras (2^14)
    );
    port (
        clk      : in  std_logic;                                    -- Reloj del sistema
        wr_ena   : in  std_logic;                                    -- Habilitación de escritura
        addr_rd  : in  std_logic_vector(addr_width-1 downto 0);      -- Bus 14bits que indica la posicion de memoria de lectura
        addr_wr  : in  std_logic_vector(addr_width-1 downto 0);      -- Bus 14bits que indica la posicion de memoria de escritura
        data_in  : in  std_logic_vector(d_width-1 downto 0);         -- Muestra de 12bits que entra para ser almacenada
        data_out : out std_logic_vector(d_width-1 downto 0)          -- Muestra de 12 bits que sale leida del puerto de lectura
    );

end memRAM;

architecture logic of memRAM is

    -- Definición del array de memoria RAM 
    -- 2**14 es 2^14    //  VECTORES: addr_width)-1 crea los indices de la memoria // d_width-1 cada fila contiene 12 columnas 
    type memory is array((2**addr_width)-1 downto 0) of std_logic_vector(d_width-1 downto 0);
    signal ram : memory ;

begin

-- Proceso síncrono de lectura/escritura (Sintaxis del PDF)
    process (clk)
    begin
        if rising_edge(clk) then
            -- Canal de escritura síncrono
            if (wr_ena = '1') then -- Guarda data_in en la celda que diga addr_wr
                ram(to_integer(unsigned(addr_wr))) <= data_in; -- Unsigned en VHDL: interpreta estos 14bits como un entero positivo, to integer: binario a numero decimal
            end if;
   
            -- Siempre saca a data_out lo que haya en la celda que diga addr_rd
            data_out <= ram(to_integer(unsigned(addr_rd)));
        end if;
    end process;


end logic;
