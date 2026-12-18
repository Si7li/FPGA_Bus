library ieee;
use ieee.std_logic_1164.all;
use work.bus_pkg.all;

entity bus_system is
  port (
    clk       : in  std_logic;
    rst       : in  std_logic;
    -- Master 0 command interface
    m0_start  : in  std_logic;
    m0_we     : in  std_logic;
    m0_addr   : in  addr_t;
    m0_wdata  : in  data_t;
    m0_rdata  : out data_t;
    m0_done   : out std_logic;
    m0_err    : out std_logic;
    m0_busy   : out std_logic;
    -- Master 1 command interface
    m1_start  : in  std_logic;
    m1_we     : in  std_logic;
    m1_addr   : in  addr_t;
    m1_wdata  : in  data_t;
    m1_rdata  : out data_t;
    m1_done   : out std_logic;
    m1_err    : out std_logic;
    m1_busy   : out std_logic;
    -- GPIO pins
    switches  : in  data_t;
    leds      : out data_t
  );
end entity bus_system;

architecture structural of bus_system is
  -- master <-> arbiter / interconnect
  signal req      : std_logic_vector(N_MASTERS-1 downto 0);
  signal gnt      : std_logic_vector(N_MASTERS-1 downto 0);
  signal m_valid  : std_logic_vector(N_MASTERS-1 downto 0);
  signal m_we     : std_logic_vector(N_MASTERS-1 downto 0);
  signal m_addr   : addr_array(0 to N_MASTERS-1);
  signal m_wdata  : data_array(0 to N_MASTERS-1);
  signal m_ready  : std_logic_vector(N_MASTERS-1 downto 0);
  signal m_err    : std_logic_vector(N_MASTERS-1 downto 0);
  signal m_rdata  : data_t;

  signal owner    : natural range 0 to N_MASTERS-1;
  signal arb_busy : std_logic;

  -- interconnect <-> slaves
  signal s_sel    : std_logic_vector(N_SLAVES-1 downto 0);
  signal s_we     : std_logic;
  signal s_addr   : addr_t;
  signal s_wdata  : data_t;
  signal s_ready  : std_logic_vector(N_SLAVES-1 downto 0);
  signal s_rdata  : data_array(0 to N_SLAVES-1);
begin

  ---------------------------------------------------------------------------
  -- Masters
  ---------------------------------------------------------------------------
  u_m0 : entity work.bus_master
    port map (
      clk => clk, rst => rst,
      start => m0_start, we => m0_we, addr => m0_addr, wdata => m0_wdata,
      rdata => m0_rdata, done => m0_done, err => m0_err, busy => m0_busy,
      req => req(0), gnt => gnt(0), valid => m_valid(0), bus_we => m_we(0),
      bus_addr => m_addr(0), bus_wdata => m_wdata(0),
      ready => m_ready(0), bus_err => m_err(0), bus_rdata => m_rdata
    );

  u_m1 : entity work.bus_master
    port map (
      clk => clk, rst => rst,
      start => m1_start, we => m1_we, addr => m1_addr, wdata => m1_wdata,
      rdata => m1_rdata, done => m1_done, err => m1_err, busy => m1_busy,
      req => req(1), gnt => gnt(1), valid => m_valid(1), bus_we => m_we(1),
      bus_addr => m_addr(1), bus_wdata => m_wdata(1),
      ready => m_ready(1), bus_err => m_err(1), bus_rdata => m_rdata
    );

  ---------------------------------------------------------------------------
  -- Arbiter
  ---------------------------------------------------------------------------
  u_arb : entity work.bus_arbiter
    generic map (N => N_MASTERS)
    port map (
      clk => clk, rst => rst,
      req => req, gnt => gnt, owner => owner, busy => arb_busy
    );

  ---------------------------------------------------------------------------
  -- Interconnect (mux + address decoder + default slave)
  ---------------------------------------------------------------------------
  u_ic : entity work.bus_interconnect
    port map (
      clk => clk, rst => rst,
      arb_busy => arb_busy, owner => owner,
      m_valid => m_valid, m_we => m_we, m_addr => m_addr, m_wdata => m_wdata,
      m_ready => m_ready, m_err => m_err, m_rdata => m_rdata,
      s_sel => s_sel, s_we => s_we, s_addr => s_addr, s_wdata => s_wdata,
      s_ready => s_ready, s_rdata => s_rdata
    );

  ---------------------------------------------------------------------------
  -- Slaves
  ---------------------------------------------------------------------------
  u_ram0 : entity work.ram_slave
    generic map (ADDR_BITS => 6, WAIT_STATES => 0)
    port map (
      clk => clk, rst => rst, sel => s_sel(SLAVE_RAM0), we => s_we,
      addr => s_addr, wdata => s_wdata,
      rdata => s_rdata(SLAVE_RAM0), ready => s_ready(SLAVE_RAM0)
    );

  u_ram1 : entity work.ram_slave
    generic map (ADDR_BITS => 6, WAIT_STATES => 1)
    port map (
      clk => clk, rst => rst, sel => s_sel(SLAVE_RAM1), we => s_we,
      addr => s_addr, wdata => s_wdata,
      rdata => s_rdata(SLAVE_RAM1), ready => s_ready(SLAVE_RAM1)
    );

  u_gpio : entity work.gpio_slave
    generic map (WAIT_STATES => 2)
    port map (
      clk => clk, rst => rst, sel => s_sel(SLAVE_GPIO), we => s_we,
      addr => s_addr, wdata => s_wdata,
      rdata => s_rdata(SLAVE_GPIO), ready => s_ready(SLAVE_GPIO),
      leds => leds, switches => switches
    );

end architecture structural;
