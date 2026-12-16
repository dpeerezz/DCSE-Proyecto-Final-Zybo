library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity axi_adc_ctrl_v1_0_S00_AXI is
	generic (
		C_S_AXI_DATA_WIDTH : integer := 32;
		C_S_AXI_ADDR_WIDTH : integer := 4
	);
	port (
		-- Pines fisicos del Pmod AD1
		SDATA : in std_logic;
		CS : out std_logic;
		SCLK : out std_logic;

		-- Salidas directas hacia bloque DSP (Hito 4)
		adc_data_out : out std_logic_vector(11 downto 0);
		adc_drdy_out : out std_logic;

		-- Interfaz AXI4-Lite Slave
		S_AXI_ACLK : in std_logic;
		S_AXI_ARESETN : in std_logic;
		S_AXI_AWADDR : in std_logic_vector(C_S_AXI_ADDR_WIDTH-1 downto 0);
		S_AXI_AWPROT : in std_logic_vector(2 downto 0);
		S_AXI_AWVALID : in std_logic;
		S_AXI_AWREADY : out std_logic;
		S_AXI_WDATA : in std_logic_vector(C_S_AXI_DATA_WIDTH-1 downto 0);
		S_AXI_WSTRB : in std_logic_vector((C_S_AXI_DATA_WIDTH/8)-1 downto 0);
		S_AXI_WVALID : in std_logic;
		S_AXI_WREADY : out std_logic;
		S_AXI_BRESP : out std_logic_vector(1 downto 0);
		S_AXI_BVALID : out std_logic;
		S_AXI_BREADY : in std_logic;
		S_AXI_ARADDR : in std_logic_vector(C_S_AXI_ADDR_WIDTH-1 downto 0);
		S_AXI_ARPROT : in std_logic_vector(2 downto 0);
		S_AXI_ARVALID : in std_logic;
		S_AXI_ARREADY : out std_logic;
		S_AXI_RDATA : out std_logic_vector(C_S_AXI_DATA_WIDTH-1 downto 0);
		S_AXI_RRESP : out std_logic_vector(1 downto 0);
		S_AXI_RVALID : out std_logic;
		S_AXI_RREADY : in std_logic
	);
end axi_adc_ctrl_v1_0_S00_AXI;

architecture arch_imp of axi_adc_ctrl_v1_0_S00_AXI is

	signal axi_awaddr : std_logic_vector(C_S_AXI_ADDR_WIDTH-1 downto 0);
	signal axi_awready : std_logic;
	signal axi_wready : std_logic;
	signal axi_bresp : std_logic_vector(1 downto 0);
	signal axi_bvalid : std_logic;
	signal axi_araddr : std_logic_vector(C_S_AXI_ADDR_WIDTH-1 downto 0);
	signal axi_arready : std_logic;
	signal axi_rdata : std_logic_vector(C_S_AXI_DATA_WIDTH-1 downto 0);
	signal axi_rresp : std_logic_vector(1 downto 0);
	signal axi_rvalid : std_logic;

	constant ADDR_LSB : integer := (C_S_AXI_DATA_WIDTH/32) + 1;
	constant OPT_MEM_ADDR_BITS : integer := 1;

	signal slv_reg0 : std_logic_vector(C_S_AXI_DATA_WIDTH-1 downto 0);
	signal slv_reg1 : std_logic_vector(C_S_AXI_DATA_WIDTH-1 downto 0);
	signal slv_reg2 : std_logic_vector(C_S_AXI_DATA_WIDTH-1 downto 0);
	signal slv_reg3 : std_logic_vector(C_S_AXI_DATA_WIDTH-1 downto 0);
	signal slv_reg_rden : std_logic;
	signal slv_reg_wren : std_logic;
	signal reg_data_out : std_logic_vector(C_S_AXI_DATA_WIDTH-1 downto 0);
	signal byte_index : integer;
	signal aw_en : std_logic;

	-- Componentes del controlador ADC
	component prescaler_adc is
		Port (
			clk100 : in STD_LOGIC;
			nRST : in STD_LOGIC;
			sclk_en : in STD_LOGIC;
			SCLK : out STD_LOGIC;
			sample_tick : out STD_LOGIC
		);
	end component;

	component fsm_adc is
		Port (
			clk100 : in STD_LOGIC;
			nRST : in STD_LOGIC;
			START : in STD_LOGIC;
			sample_tick : in STD_LOGIC;
			CS : out STD_LOGIC;
			sclk_en : out STD_LOGIC;
			DRDY : out STD_LOGIC
		);
	end component;

	component ShiftReg_adc is
		Port (
			clk100 : in STD_LOGIC;
			nRST : in STD_LOGIC;
			SDATA : in STD_LOGIC;
			shift_en : in STD_LOGIC;
			latch_en : in STD_LOGIC;
			data_out : out STD_LOGIC_VECTOR (11 downto 0)
		);
	end component;

	-- Senales internas de interconexion y muestreo Nyquist
	signal s_sclk_en : std_logic;
	signal s_sample_tick : std_logic;
	signal s_drdy : std_logic;
	signal s_drdy_d : std_logic := '0';
	signal s_adc_data : std_logic_vector(11 downto 0);
	signal s_drdy_flag : std_logic := '0';
	signal s_start : std_logic := '0';
	signal reg0_0_d : std_logic := '0';
	signal cnt_nyquist : integer range 0 to 999 := 0; -- 100 MHz / 1000 = 100 kHz

begin
	S_AXI_AWREADY <= axi_awready;
	S_AXI_WREADY <= axi_wready;
	S_AXI_BRESP <= axi_bresp;
	S_AXI_BVALID <= axi_bvalid;
	S_AXI_ARREADY <= axi_arready;
	S_AXI_RDATA <= axi_rdata;
	S_AXI_RRESP <= axi_rresp;
	S_AXI_RVALID <= axi_rvalid;

	adc_data_out <= s_adc_data;
	adc_drdy_out <= s_drdy_d;

	process (S_AXI_ACLK)
	begin
		if rising_edge(S_AXI_ACLK) then
			if S_AXI_ARESETN = '0' then
				axi_awready <= '0';
				aw_en <= '1';
			else
				if (axi_awready = '0' and S_AXI_AWVALID = '1' and S_AXI_WVALID = '1' and aw_en = '1') then
					axi_awready <= '1';
					aw_en <= '0';
				elsif (S_AXI_BREADY = '1' and axi_bvalid = '1') then
					aw_en <= '1';
					axi_awready <= '0';
				else
					axi_awready <= '0';
				end if;
			end if;
		end if;
	end process;

	process (S_AXI_ACLK)
	begin
		if rising_edge(S_AXI_ACLK) then
			if S_AXI_ARESETN = '0' then
				axi_awaddr <= (others => '0');
			else
				if (axi_awready = '0' and S_AXI_AWVALID = '1' and S_AXI_WVALID = '1' and aw_en = '1') then
					axi_awaddr <= S_AXI_AWADDR;
				end if;
			end if;
		end if;
	end process;

	process (S_AXI_ACLK)
	begin
		if rising_edge(S_AXI_ACLK) then
			if S_AXI_ARESETN = '0' then
				axi_wready <= '0';
			else
				if (axi_wready = '0' and S_AXI_WVALID = '1' and S_AXI_AWVALID = '1' and aw_en = '1') then
					axi_wready <= '1';
				else
					axi_wready <= '0';
				end if;
			end if;
		end if;
	end process;

	slv_reg_wren <= axi_wready and S_AXI_WVALID and axi_awready and S_AXI_AWVALID;

	process (S_AXI_ACLK)
		variable loc_addr : std_logic_vector(OPT_MEM_ADDR_BITS downto 0);
	begin
		if rising_edge(S_AXI_ACLK) then
			if S_AXI_ARESETN = '0' then
				slv_reg0 <= (others => '0');
				slv_reg1 <= (others => '0');
				slv_reg2 <= (others => '0');
				slv_reg3 <= (others => '0');
			else
				loc_addr := axi_awaddr(ADDR_LSB + OPT_MEM_ADDR_BITS downto ADDR_LSB);
				if (slv_reg_wren = '1') then
					case loc_addr is
						when b"00" =>
							for byte_index in 0 to (C_S_AXI_DATA_WIDTH/8-1) loop
								if (S_AXI_WSTRB(byte_index) = '1') then
									slv_reg0(byte_index*8+7 downto byte_index*8) <= S_AXI_WDATA(byte_index*8+7 downto byte_index*8);
								end if;
							end loop;
						when b"01" =>
							for byte_index in 0 to (C_S_AXI_DATA_WIDTH/8-1) loop
								if (S_AXI_WSTRB(byte_index) = '1') then
									slv_reg1(byte_index*8+7 downto byte_index*8) <= S_AXI_WDATA(byte_index*8+7 downto byte_index*8);
								end if;
							end loop;
						when b"10" =>
							for byte_index in 0 to (C_S_AXI_DATA_WIDTH/8-1) loop
								if (S_AXI_WSTRB(byte_index) = '1') then
									slv_reg2(byte_index*8+7 downto byte_index*8) <= S_AXI_WDATA(byte_index*8+7 downto byte_index*8);
								end if;
							end loop;
						when b"11" =>
							for byte_index in 0 to (C_S_AXI_DATA_WIDTH/8-1) loop
								if (S_AXI_WSTRB(byte_index) = '1') then
									slv_reg3(byte_index*8+7 downto byte_index*8) <= S_AXI_WDATA(byte_index*8+7 downto byte_index*8);
								end if;
							end loop;
						when others =>
							slv_reg0 <= slv_reg0;
							slv_reg1 <= slv_reg1;
							slv_reg2 <= slv_reg2;
							slv_reg3 <= slv_reg3;
					end case;
				end if;
			end if;
		end if;
	end process;

	process (S_AXI_ACLK)
	begin
		if rising_edge(S_AXI_ACLK) then
			if S_AXI_ARESETN = '0' then
				axi_bvalid <= '0';
				axi_bresp <= "00";
			else
				if (axi_awready = '1' and S_AXI_AWVALID = '1' and axi_wready = '1' and S_AXI_WVALID = '1' and axi_bvalid = '0') then
					axi_bvalid <= '1';
					axi_bresp <= "00";
				elsif (S_AXI_BREADY = '1' and axi_bvalid = '1') then
					axi_bvalid <= '0';
				end if;
			end if;
		end if;
	end process;

	process (S_AXI_ACLK)
	begin
		if rising_edge(S_AXI_ACLK) then
			if S_AXI_ARESETN = '0' then
				axi_arready <= '0';
				axi_araddr <= (others => '1');
			else
				if (axi_arready = '0' and S_AXI_ARVALID = '1') then
					axi_arready <= '1';
					axi_araddr <= S_AXI_ARADDR;
				else
					axi_arready <= '0';
				end if;
			end if;
		end if;
	end process;

	process (S_AXI_ACLK)
	begin
		if rising_edge(S_AXI_ACLK) then
			if S_AXI_ARESETN = '0' then
				axi_rvalid <= '0';
				axi_rresp <= "00";
			else
				if (axi_arready = '1' and S_AXI_ARVALID = '1' and axi_rvalid = '0') then
					axi_rvalid <= '1';
					axi_rresp <= "00";
				elsif (axi_rvalid = '1' and S_AXI_RREADY = '1') then
					axi_rvalid <= '0';
				end if;
			end if;
		end if;
	end process;

	slv_reg_rden <= axi_arready and S_AXI_ARVALID and (not axi_rvalid);

	process (slv_reg0, s_adc_data, s_drdy_flag, slv_reg3, axi_araddr)
		variable loc_addr : std_logic_vector(OPT_MEM_ADDR_BITS downto 0);
	begin
		loc_addr := axi_araddr(ADDR_LSB + OPT_MEM_ADDR_BITS downto ADDR_LSB);
		case loc_addr is
			when b"00" =>
				reg_data_out <= slv_reg0;
			when b"01" =>
				reg_data_out <= x"00000" & s_adc_data;
			when b"10" =>
				reg_data_out <= x"0000000" & "000" & s_drdy_flag;
			when b"11" =>
				reg_data_out <= slv_reg3;
			when others =>
				reg_data_out <= (others => '0');
		end case;
	end process;

	process (S_AXI_ACLK) is
	begin
		if rising_edge (S_AXI_ACLK) then
			if (S_AXI_ARESETN = '0') then
				axi_rdata <= (others => '0');
			else
				if (slv_reg_rden = '1') then
					axi_rdata <= reg_data_out;
				end if;
			end if;
		end if;
	end process;

	-- Generacion de disparo automatico a 100 kHz (Nyquist) o disparo manual por flanco
	process(S_AXI_ACLK)
	begin
		if rising_edge(S_AXI_ACLK) then
			if S_AXI_ARESETN = '0' then
				cnt_nyquist <= 0;
				reg0_0_d <= '0';
				s_start <= '0';
				s_drdy_flag <= '0';
				s_drdy_d <= '0';
			else
				reg0_0_d <= slv_reg0(0);
				s_drdy_d <= s_drdy;

				if slv_reg0(1) = '1' then
					if cnt_nyquist = 999 then
						cnt_nyquist <= 0;
						s_start <= '1';
					else
						cnt_nyquist <= cnt_nyquist + 1;
						s_start <= '0';
					end if;
				else
					cnt_nyquist <= 0;
					if slv_reg0(0) = '1' and reg0_0_d = '0' then
						s_start <= '1';
					else
						s_start <= '0';
					end if;
				end if;

				if s_drdy = '1' then
					s_drdy_flag <= '1';
				elsif (slv_reg_rden = '1' and axi_araddr(3 downto 2) = "01") then
					s_drdy_flag <= '0';
				end if;
			end if;
		end if;
	end process;

	U_Prescaler : prescaler_adc
		port map (
			clk100 => S_AXI_ACLK,
			nRST => S_AXI_ARESETN,
			sclk_en => s_sclk_en,
			SCLK => SCLK,
			sample_tick => s_sample_tick
		);

	U_FSM : fsm_adc
		port map (
			clk100 => S_AXI_ACLK,
			nRST => S_AXI_ARESETN,
			START => s_start,
			sample_tick => s_sample_tick,
			CS => CS,
			sclk_en => s_sclk_en,
			DRDY => s_drdy
		);

	U_ShiftReg : ShiftReg_adc
		port map (
			clk100 => S_AXI_ACLK,
			nRST => S_AXI_ARESETN,
			SDATA => SDATA,
			shift_en => s_sample_tick,
			latch_en => s_drdy,
			data_out => s_adc_data
		);

end arch_imp;