----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date: 16.12.2026 13:14:20
-- Design Name: 
-- Module Name: freq_estimator - Behavioral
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

entity freq_estimator is
    generic (
        FS_HZ : integer := 100000 -- Frecuencia de muestreo del ADC (100 kHz)
    );
    Port (
        clk100         : in  STD_LOGIC;
        nRST           : in  STD_LOGIC;
        enable         : in  STD_LOGIC;
        sample_in      : in  STD_LOGIC_VECTOR (11 downto 0);
        sample_valid   : in  STD_LOGIC;
        freq_hz        : out STD_LOGIC_VECTOR (31 downto 0);
        period_samples : out STD_LOGIC_VECTOR (15 downto 0);
        freq_valid     : out STD_LOGIC
    );
end freq_estimator;

architecture Behavioral of freq_estimator is
    constant LOW_THRESH  : unsigned(11 downto 0) := to_unsigned(1948, 12); -- 2048 - 100 (histeresis)
    constant HIGH_THRESH : unsigned(11 downto 0) := to_unsigned(2148, 12); -- 2048 + 100 (histeresis)
    constant TIMEOUT_MAX : integer := 200000; -- 2 segundos a 100 kHz

    signal armed           : std_logic := '0';
    signal first_edge_seen : std_logic := '0';
    signal sample_cnt      : integer range 0 to 200001 := 0;

    -- Divisor entero secuencial (32 ciclos) para calcular FS_HZ / period_samples
    type div_state_type is (DIV_IDLE, DIV_RUN, DIV_DONE);
    signal div_state      : div_state_type := DIV_IDLE;
    signal div_start      : std_logic := '0';
    signal latched_period : unsigned(15 downto 0) := (others => '0');
    signal dividend       : unsigned(31 downto 0) := (others => '0');
    signal divisor        : unsigned(31 downto 0) := (others => '0');
    signal quotient       : unsigned(31 downto 0) := (others => '0');
    signal rem_reg        : unsigned(31 downto 0) := (others => '0');
    signal bit_cnt        : integer range 0 to 31 := 0;
begin
    -- Proceso 1: Deteccion de cruces ascendentes con histeresis Schmitt
    process(clk100)
        variable v_sample : unsigned(11 downto 0);
    begin
        if rising_edge(clk100) then
            if nRST = '0' or enable = '0' then
                armed           <= '0';
                first_edge_seen <= '0';
                sample_cnt      <= 0;
                latched_period  <= (others => '0');
                period_samples  <= (others => '0');
                div_start       <= '0';
            else
                div_start <= '0';

                if sample_valid = '1' then
                    v_sample := unsigned(sample_in);

                    if v_sample < LOW_THRESH then
                        armed <= '1';
                        if first_edge_seen = '1' then
                            if sample_cnt >= TIMEOUT_MAX then
                                first_edge_seen <= '0';
                                sample_cnt      <= 0;
                                period_samples  <= (others => '0');
                            else
                                sample_cnt <= sample_cnt + 1;
                            end if;
                        end if;

                    elsif armed = '1' and v_sample >= HIGH_THRESH then
                        armed <= '0';
                        if first_edge_seen = '0' then
                            first_edge_seen <= '1';
                            sample_cnt      <= 1;
                        else
                            latched_period <= to_unsigned(sample_cnt, 16);
                            period_samples <= std_logic_vector(to_unsigned(sample_cnt, 16));
                            div_start      <= '1';
                            sample_cnt     <= 1;
                        end if;

                    else
                        if first_edge_seen = '1' then
                            if sample_cnt >= TIMEOUT_MAX then
                                first_edge_seen <= '0';
                                sample_cnt      <= 0;
                                period_samples  <= (others => '0');
                            else
                                sample_cnt <= sample_cnt + 1;
                            end if;
                        end if;
                    end if;
                end if;
            end if;
        end if;
    end process;

    -- Proceso 2: Divisor entero secuencial FS_HZ / latched_period
    process(clk100)
        variable v_rem : unsigned(31 downto 0);
    begin
        if rising_edge(clk100) then
            if nRST = '0' or enable = '0' then
                div_state  <= DIV_IDLE;
                dividend   <= (others => '0');
                divisor    <= (others => '0');
                quotient   <= (others => '0');
                rem_reg    <= (others => '0');
                bit_cnt    <= 0;
                freq_hz    <= (others => '0');
                freq_valid <= '0';
            else
                if sample_valid = '1' and first_edge_seen = '1' and sample_cnt >= TIMEOUT_MAX then
                    freq_hz    <= (others => '0');
                    freq_valid <= '0';
                end if;

                case div_state is
                    when DIV_IDLE =>
                        if div_start = '1' and latched_period > 0 then
                            dividend  <= to_unsigned(FS_HZ, 32);
                            divisor   <= resize(latched_period, 32);
                            quotient  <= (others => '0');
                            rem_reg   <= (others => '0');
                            bit_cnt   <= 31;
                            div_state <= DIV_RUN;
                        end if;

                    when DIV_RUN =>
                        v_rem := rem_reg(30 downto 0) & dividend(bit_cnt);
                        if v_rem >= divisor then
                            rem_reg           <= v_rem - divisor;
                            quotient(bit_cnt) <= '1';
                        else
                            rem_reg           <= v_rem;
                            quotient(bit_cnt) <= '0';
                        end if;

                        if bit_cnt = 0 then
                            div_state <= DIV_DONE;
                        else
                            bit_cnt <= bit_cnt - 1;
                        end if;

                    when DIV_DONE =>
                        freq_hz    <= std_logic_vector(quotient);
                        freq_valid <= '1';
                        div_state  <= DIV_IDLE;
                end case;
            end if;
        end if;
    end process;
end Behavioral;