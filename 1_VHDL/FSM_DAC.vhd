----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date: 10.11.2026 16:28:09
-- Design Name: 
-- Module Name: FSM_DAC - Behavioral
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

entity FSM_DAC is
    Port (
        clkDiv   : in  std_logic;
        nRST     : in  std_logic;
        START    : in  std_logic;
        LoadData : out std_logic;
        enShift  : out std_logic;
        nSYNC    : out std_logic;
        DONE     : out std_logic    
     );
end FSM_DAC;

architecture logic of FSM_DAC is

    -- Definimos a los 3 estados de la FSM
    type state_type is (IDLE, ShiftOut, SyncData);
    signal current_state, next_state : state_type;
    
    -- Contador interno 4bits
    signal ShiftCounter : unsigned(3 downto 0) := (others => '0');
    
begin

    process (clkDiv, nRST)
    begin
        if (nRST = '0') then
            current_state <= IDLE;
            ShiftCounter <= (others => '0');
        elsif rising_edge (clkDiv) then
            current_state <= next_state;
            
                if(current_state = ShiftOut) then -- enviando bits
                    if(ShiftCounter = "1111") then  -- si llega a 15 bits lo reinicia
                        ShiftCounter <= (others => '0'); -- estados: IDLE o SyncData mantiene el contador a 0 para estar preparado para la siguiente transmision
                    else
                        ShiftCounter <= ShiftCounter + 1; -- si no es 15 va sumando
                    end if;
                else 
                    ShiftCounter <= (others => '0'); -- estados: IDLE o SyncData
                end if;
        end if;                    
    end process;
    
    -- Logica combinacional
    process (current_state, START, ShiftCounter) --No lleva reloj porque actua de inmediato
    begin
        next_state <= current_state;    --Valores por defecto
        enShift    <= '0';
        DONE       <= '0';
        nSYNC      <= '1';
        LoadData   <= '0';

        case current_state is
            when IDLE =>
                enShift  <= '0';
                DONE     <= '1'; --libre al exterior
                nSYNC    <= '1'; --SPI inactivo
                LoadData <= '1'; --Deja ordenado cargar 16 bits
                if (START = '1') then
                    next_state <= ShiftOut; --Transicion
                end if;

            when ShiftOut =>
                enShift  <= '1'; --Habilita desplazamiento de bits
                DONE     <= '0';
                nSYNC    <= '0'; --Activa el Pmod DA2 para recibir datos
                LoadData <= '0';
                if (ShiftCounter = "1111") then
                    next_state <= SyncData;
                end if;

            when SyncData =>
                enShift  <= '0';
                DONE     <= '0';
                nSYNC    <= '1';
                LoadData <= '0';
                if (START = '0') then
                    next_state <= IDLE;
                end if;
        end case;
    end process;
        
end logic;
