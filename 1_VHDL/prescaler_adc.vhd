----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date: 01.12.2026 16:33:07
-- Design Name: 
-- Module Name: prescaler_adc - Behavioral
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

-- Uncomment the following library declaration if using
-- arithmetic functions with Signed or Unsigned values
--use IEEE.NUMERIC_STD.ALL;

-- Uncomment the following library declaration if instantiating
-- any Xilinx leaf cells in this code.
--library UNISIM;
--use UNISIM.VComponents.all;

entity prescaler_adc is
    Port (
    clk100 : in STD_LOGIC; -- Reloj principal de la placa
    nRST : in STD_LOGIC; -- Reset activo a nivel bajo
    sclk_en : in STD_LOGIC; -- Habilitacion
    SCLK : out STD_LOGIC; -- Reloj serie
    sample_tick : out STD_LOGIC -- Pulso de un ciclo de clk100 en cada flanco de subida de SCLK
    );
end prescaler_adc;

architecture Behavioral of prescaler_adc is
    signal cnt_div : integer range 0 to 9 := 0; 
begin                                           
    process(clk100)                             
    begin                                       
        if rising_edge(clk100) then -- Si hay flanco positivo en clk 100.          
            if nRST = '0' then -- Si nRST está activo a nivel bajo se resetean las variables.                  
                cnt_div     <= 0; 
                SCLK        <= '1';           
                sample_tick <= '0'; 
            -- Si hay habilitacion, se mira si cnt_div es 9. Si lo es, vuelve a 0. Sino, se le suma 1.              
            elsif sclk_en = '1' then   
                if cnt_div = 9 then           
                    cnt_div <= 0;             
                else                          
                    cnt_div <= cnt_div + 1;     
                end if;                         
                -- Aqui creamos la division del clock con cnt_div.
                if cnt_div < 5 then             
                    SCLK <= '0';                
                else                            
                    SCLK <= '1';                
                end if;                         
                -- Cuando SCLK pasa a un nivel activo, se habilita durante un pulso la captura
                if cnt_div = 5 then             
                    sample_tick <= '1';         
                else                            
                    sample_tick <= '0';         
                end if;
            -- Si sclk_en está en 0, la FSM no esta en 'Shifting',entonces deja todo preparado.                             
            else                                
                cnt_div     <= 0;               
                SCLK        <= '1';             
                sample_tick <= '0';             
            end if;                             
        end if;                                 
    end process;                                
end Behavioral;
