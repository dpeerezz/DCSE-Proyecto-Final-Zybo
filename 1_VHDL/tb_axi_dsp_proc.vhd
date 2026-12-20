----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date: 16.12.2026 13:56:08
-- Design Name: 
-- Module Name: tb_axi_dsp_proc - Behavioral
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

entity tb_axi_dsp_proc is
end tb_axi_dsp_proc;

architecture Behavioral of tb_axi_dsp_proc is
    component hito3_bd_wrapper is
        port (
            S00_AXI_0_araddr  : in  STD_LOGIC_VECTOR ( 3 downto 0 );
            S00_AXI_0_arprot  : in  STD_LOGIC_VECTOR ( 2 downto 0 );
            S00_AXI_0_arready : out STD_LOGIC;
            S00_AXI_0_arvalid : in  STD_LOGIC;
            S00_AXI_0_awaddr  : in  STD_LOGIC_VECTOR ( 3 downto 0 );
            S00_AXI_0_awprot  : in  STD_LOGIC_VECTOR ( 2 downto 0 );
            S00_AXI_0_awready : out STD_LOGIC;
            S00_AXI_0_awvalid : in  STD_LOGIC;
            S00_AXI_0_bready  : in  STD_LOGIC;
            S00_AXI_0_bresp   : out STD_LOGIC_VECTOR ( 1 downto 0 );
            S00_AXI_0_bvalid  : out STD_LOGIC;
            S00_AXI_0_rdata   : out STD_LOGIC_VECTOR ( 31 downto 0 );
            S00_AXI_0_rready  : in  STD_LOGIC;
            S00_AXI_0_rresp   : out STD_LOGIC_VECTOR ( 1 downto 0 );
            S00_AXI_0_rvalid  : out STD_LOGIC;
            S00_AXI_0_wdata   : in  STD_LOGIC_VECTOR ( 31 downto 0 );
            S00_AXI_0_wready  : out STD_LOGIC;
            S00_AXI_0_wstrb   : in  STD_LOGIC_VECTOR ( 3 downto 0 );
            S00_AXI_0_wvalid  : in  STD_LOGIC;
            s00_axi_aclk_0    : in  STD_LOGIC;
            s00_axi_aresetn_0 : in  STD_LOGIC;
            sample_in_0       : in  STD_LOGIC_VECTOR ( 11 downto 0 );
            sample_valid_0    : in  STD_LOGIC
        );
    end component;

    signal clk100       : std_logic := '0';
    signal aresetn      : std_logic := '0';
    signal sample_in    : std_logic_vector(11 downto 0) := std_logic_vector(to_unsigned(2048, 12));
    signal sample_valid : std_logic := '0';
    signal sim_enable   : std_logic := '0';

    signal awaddr  : std_logic_vector(3 downto 0) := (others => '0');
    signal awprot  : std_logic_vector(2 downto 0) := (others => '0');
    signal awvalid : std_logic := '0';
    signal awready : std_logic;
    signal wdata   : std_logic_vector(31 downto 0) := (others => '0');
    signal wstrb   : std_logic_vector(3 downto 0) := (others => '0');
    signal wvalid  : std_logic := '0';
    signal wready  : std_logic;
    signal bresp   : std_logic_vector(1 downto 0);
    signal bvalid  : std_logic;
    signal bready  : std_logic := '0';
    signal araddr  : std_logic_vector(3 downto 0) := (others => '0');
    signal arprot  : std_logic_vector(2 downto 0) := (others => '0');
    signal arvalid : std_logic := '0';
    signal arready : std_logic;
    signal rdata   : std_logic_vector(31 downto 0);
    signal rresp   : std_logic_vector(1 downto 0);
    signal rvalid  : std_logic;
    signal rready  : std_logic := '0';

    signal read_mav    : std_logic_vector(31 downto 0) := (others => '0');
    signal read_freq   : std_logic_vector(31 downto 0) := (others => '0');
    signal read_status : std_logic_vector(31 downto 0) := (others => '0');
begin
    UUT : hito3_bd_wrapper
        port map (
            S00_AXI_0_araddr  => araddr,
            S00_AXI_0_arprot  => arprot,
            S00_AXI_0_arready => arready,
            S00_AXI_0_arvalid => arvalid,
            S00_AXI_0_awaddr  => awaddr,
            S00_AXI_0_awprot  => awprot,
            S00_AXI_0_awready => awready,
            S00_AXI_0_awvalid => awvalid,
            S00_AXI_0_bready  => bready,
            S00_AXI_0_bresp   => bresp,
            S00_AXI_0_bvalid  => bvalid,
            S00_AXI_0_rdata   => rdata,
            S00_AXI_0_rready  => rready,
            S00_AXI_0_rresp   => rresp,
            S00_AXI_0_rvalid  => rvalid,
            S00_AXI_0_wdata   => wdata,
            S00_AXI_0_wready  => wready,
            S00_AXI_0_wstrb   => wstrb,
            S00_AXI_0_wvalid  => wvalid,
            s00_axi_aclk_0    => clk100,
            s00_axi_aresetn_0 => aresetn,
            sample_in_0       => sample_in,
            sample_valid_0    => sample_valid
        );

    clk100 <= not clk100 after 5 ns; -- 100 MHz

    -- Generador de muestras a Fs = 100 kHz (1 pulso cada 1000 ciclos = 10 us)
    -- Senal periodica de 200 muestras/ciclo (500 Hz) y amplitud +-1000 cuentas -> MAV = 1000
    sample_gen : process(clk100)
        variable clk_cnt   : integer range 0 to 999 := 0;
        variable phase_cnt : integer range 0 to 199 := 0;
    begin
        if rising_edge(clk100) then
            if aresetn = '0' or sim_enable = '0' then
                clk_cnt      := 0;
                phase_cnt    := 0;
                sample_valid <= '0';
                sample_in    <= std_logic_vector(to_unsigned(2048, 12));
            else
                if clk_cnt = 999 then
                    clk_cnt      := 0;
                    sample_valid <= '1';
                    if phase_cnt < 100 then
                        sample_in <= std_logic_vector(to_unsigned(3048, 12)); -- 2048 + 1000
                    else
                        sample_in <= std_logic_vector(to_unsigned(1048, 12)); -- 2048 - 1000
                    end if;

                    if phase_cnt = 199 then
                        phase_cnt := 0;
                    else
                        phase_cnt := phase_cnt + 1;
                    end if;
                else
                    clk_cnt      := clk_cnt + 1;
                    sample_valid <= '0';
                end if;
            end if;
        end if;
    end process;

    -- Secuencia de transacciones AXI4-Lite y verificacion automatica
    stim_proc : process
        procedure axi_write(addr : in std_logic_vector(3 downto 0); data : in std_logic_vector(31 downto 0)) is
        begin
            wait until rising_edge(clk100);
            awaddr  <= addr;
            awvalid <= '1';
            wdata   <= data;
            wstrb   <= "1111";
            wvalid  <= '1';
            bready  <= '1';
            wait until (awready = '1' and wready = '1');
            wait until rising_edge(clk100);
            awvalid <= '0';
            wvalid  <= '0';
            wait until bvalid = '1';
            wait until rising_edge(clk100);
            bready  <= '0';
        end procedure;

        procedure axi_read(addr : in std_logic_vector(3 downto 0); signal dst : out std_logic_vector(31 downto 0)) is
        begin
            wait until rising_edge(clk100);
            araddr  <= addr;
            arvalid <= '1';
            rready  <= '1';
            wait until arready = '1';
            wait until rising_edge(clk100);
            arvalid <= '0';
            wait until rvalid = '1';
            dst     <= rdata;
            wait until rising_edge(clk100);
            rready  <= '0';
        end procedure;
    begin
        aresetn <= '0';
        wait for 100 ns;
        aresetn <= '1';
        wait for 50 ns;

        -- 1. Habilitar el modulo DSP via registro AXI4-Lite 0x00 (DSP_CTRL = 1)
        axi_write(x"0", x"00000001");
        sim_enable <= '1';

        -- 2. Esperar 1050 muestras a 100 kHz (~10.5 ms) para llenar ventana MAV (1024) y varios ciclos de 500 Hz
        wait for 10.5 ms;

        -- 3. Leer resultados dinamicamente por bus AXI4-Lite
        axi_read(x"4", read_mav);    -- DSP_MAV
        axi_read(x"8", read_freq);   -- DSP_FREQ_HZ
        axi_read(x"C", read_status); -- DSP_STATUS
        wait for 50 ns;

        assert to_integer(unsigned(read_mav(11 downto 0))) = 1000
            report "ERROR MAV: Se esperaba 1000"
            severity error;

        assert to_integer(unsigned(read_freq)) = 500
            report "ERROR FREQ: Se esperaba 500 Hz"
            severity error;

        assert to_integer(unsigned(read_status(31 downto 16))) = 200
            report "ERROR PERIODO: Se esperaba 200 muestras"
            severity error;

        assert read_status(1 downto 0) = "11"
            report "ERROR STATUS: Flags mav_valid y freq_valid no activos"
            severity error;

        report "EXITO Hito 3: MAV = 1000, Frecuencia = 500 Hz, Periodo = 200 muestras"
            severity note;
        wait;
    end process;
end Behavioral;


