library ieee;
use ieee.std_logic_1164.all;
use work.bus_pkg.all;

entity bus_interconnect is
  port (
    clk       : in  std_logic;
    rst       : in  std_logic;
    -- from the arbiter
    arb_busy  : in  std_logic;
    owner     : in  natural range 0 to N_MASTERS-1;
    -- master side
    m_valid   : in  std_logic_vector(N_MASTERS-1 downto 0);
    m_we      : in  std_logic_vector(N_MASTERS-1 downto 0);
    m_addr    : in  addr_array(0 to N_MASTERS-1);
    m_wdata   : in  data_array(0 to N_MASTERS-1);
    m_ready   : out std_logic_vector(N_MASTERS-1 downto 0);
    m_err     : out std_logic_vector(N_MASTERS-1 downto 0);
    m_rdata   : out data_t;                           -- broadcast to all masters
    -- slave side
    s_sel     : out std_logic_vector(N_SLAVES-1 downto 0);
    s_we      : out std_logic;
    s_addr    : out addr_t;
    s_wdata   : out data_t;
    s_ready   : in  std_logic_vector(N_SLAVES-1 downto 0);
    s_rdata   : in  data_array(0 to N_SLAVES-1)
  );
end entity bus_interconnect;

architecture rtl of bus_interconnect is
  -- the shared bus itself (handy to look at in the waveform)
  signal bus_valid  : std_logic;
  signal bus_we     : std_logic;
  signal bus_addr   : addr_t;
  signal bus_wdata  : data_t;
  signal bus_rdata  : data_t;
  signal bus_ready  : std_logic;
  signal bus_err    : std_logic;

  signal slave_idx  : natural range 0 to N_SLAVES;    -- N_SLAVES = unmapped
  signal dflt_ready : std_logic := '0';
begin

  ---------------------------------------------------------------------------
  -- 1. Master multiplexer
  ---------------------------------------------------------------------------
  bus_valid <= m_valid(owner) when arb_busy = '1' else '0';
  bus_we    <= m_we(owner)    when arb_busy = '1' else '0';
  bus_addr  <= m_addr(owner)  when arb_busy = '1' else (others => '0');
  bus_wdata <= m_wdata(owner) when arb_busy = '1' else (others => '0');

  ---------------------------------------------------------------------------
  -- 2. Address decoder
  ---------------------------------------------------------------------------
  slave_idx <= addr_decode(bus_addr);

  gen_sel : for i in 0 to N_SLAVES-1 generate
    s_sel(i) <= '1' when bus_valid = '1' and slave_idx = i else '0';
  end generate;

  s_we    <= bus_we;
  s_addr  <= bus_addr;
  s_wdata <= bus_wdata;

  ---------------------------------------------------------------------------
  -- 3. Response multiplexer
  ---------------------------------------------------------------------------
  process (slave_idx, s_ready, s_rdata, dflt_ready)
  begin
    if slave_idx < N_SLAVES then
      bus_ready <= s_ready(slave_idx);
      bus_rdata <= s_rdata(slave_idx);
    else
      bus_ready <= dflt_ready;
      bus_rdata <= (others => '0');
    end if;
  end process;

  bus_err <= dflt_ready;

  gen_resp : for i in 0 to N_MASTERS-1 generate
    m_ready(i) <= bus_ready when arb_busy = '1' and owner = i else '0';
    m_err(i)   <= bus_err   when arb_busy = '1' and owner = i else '0';
  end generate;

  m_rdata <= bus_rdata;

  ---------------------------------------------------------------------------
  -- 4. Default slave: answers unmapped accesses with an error
  ---------------------------------------------------------------------------
  process (clk)
  begin
    if rising_edge(clk) then
      dflt_ready <= '0';
      if rst = '0' and bus_valid = '1' and slave_idx = NO_SLAVE
         and dflt_ready = '0' then
        dflt_ready <= '1';
      end if;
    end if;
  end process;

end architecture rtl;
