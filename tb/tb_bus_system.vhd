library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.env.all;
use work.bus_pkg.all;

entity tb_bus_system is
end entity tb_bus_system;

architecture sim of tb_bus_system is

  constant CLK_PERIOD : time := 10 ns;      -- 100 MHz

  type phase_t is (RESET, M0_ALONE, M1_ALONE, CONTENTION, M0_SEND_MSG,
                   M1_READ_MSG, SLOW_GPIO, BUS_ERROR, FINISHED);
  signal phase    : phase_t := RESET;
  signal c0_at    : phase_t := RESET;       -- last phase finished by cpu0
  signal c1_at    : phase_t := RESET;       -- last phase finished by cpu1

  signal clk      : std_logic := '0';
  signal rst      : std_logic := '1';
  signal sim_done : boolean   := false;

  -- Master 0 command interface
  signal m0_start : std_logic := '0';
  signal m0_we    : std_logic := '0';
  signal m0_addr  : addr_t    := (others => '0');
  signal m0_wdata : data_t    := (others => '0');
  signal m0_rdata : data_t;
  signal m0_done  : std_logic;
  signal m0_err   : std_logic;
  signal m0_busy  : std_logic;

  -- Master 1 command interface
  signal m1_start : std_logic := '0';
  signal m1_we    : std_logic := '0';
  signal m1_addr  : addr_t    := (others => '0');
  signal m1_wdata : data_t    := (others => '0');
  signal m1_rdata : data_t;
  signal m1_done  : std_logic;
  signal m1_err   : std_logic;
  signal m1_busy  : std_logic;

  -- GPIO pins
  signal switches : data_t := x"3C";
  signal leds     : data_t;

  -- error counters
  signal errors0  : natural := 0;
  signal errors1  : natural := 0;

  -----------------------------------------------------------------------------
  -- Helpers
  -----------------------------------------------------------------------------
  function hex(v : std_logic_vector) return string is
    constant DIGITS : string(1 to 16) := "0123456789ABCDEF";
    constant N      : natural := (v'length + 3) / 4;
    variable pad    : std_logic_vector(N*4-1 downto 0) := (others => '0');
    variable res    : string(1 to N);
  begin
    pad(v'length-1 downto 0) := v;
    for i in 0 to N-1 loop
      if is_x(pad(i*4+3 downto i*4)) then
        res(N-i) := 'X';
      else
        res(N-i) := DIGITS(to_integer(unsigned(pad(i*4+3 downto i*4))) + 1);
      end if;
    end loop;
    return res;
  end function;

  function to_char(d : data_t) return character is
  begin
    return character'val(to_integer(unsigned(d)));
  end function;

  function add(a : addr_t; i : natural) return addr_t is
  begin
    return std_logic_vector(unsigned(a) + i);
  end function;

  -- One bus transfer through a master's command interface.
  procedure bus_xfer(
    signal   clk        : in  std_logic;
    signal   start      : out std_logic;
    signal   we         : out std_logic;
    signal   addr       : out addr_t;
    signal   wdata      : out data_t;
    signal   done       : in  std_logic;
    signal   err        : in  std_logic;
    signal   rdata      : in  data_t;
    constant name       : in  string;
    constant is_write   : in  boolean;
    constant a          : in  addr_t;
    constant d          : in  data_t;      -- write data / expected read data
    constant expect_err : in  boolean;
    variable data_out   : out data_t;
    variable errs       : inout natural) is
  begin
    addr  <= a;
    wdata <= d;
    if is_write then we <= '1'; else we <= '0'; end if;
    start <= '1';
    wait until rising_edge(clk);
    start <= '0';
    wait until rising_edge(clk) and done = '1';
    data_out := rdata;

    if expect_err then
      if err = '1' then
        report name & " access [0x" & hex(a) & "] -> BUS ERROR (expected)";
      else
        report name & " access [0x" & hex(a) & "] -> NO error, but one was expected"
          severity error;
        errs := errs + 1;
      end if;
    elsif err = '1' then
      report name & " access [0x" & hex(a) & "] -> unexpected BUS ERROR"
        severity error;
      errs := errs + 1;
    elsif is_write then
      report name & " WRITE [0x" & hex(a) & "] <= 0x" & hex(d);
    elsif rdata /= d then
      report name & " READ  [0x" & hex(a) & "] -> 0x" & hex(rdata)
        & "  MISMATCH, expected 0x" & hex(d) severity error;
      errs := errs + 1;
    else
      report name & " READ  [0x" & hex(a) & "] -> 0x" & hex(rdata) & "  OK";
    end if;
  end procedure;

begin

  -----------------------------------------------------------------------------
  -- Clock
  -----------------------------------------------------------------------------
  clk <= not clk after CLK_PERIOD / 2 when not sim_done else '0';

  -----------------------------------------------------------------------------
  -- Device under test
  -----------------------------------------------------------------------------
  dut : entity work.bus_system
    port map (
      clk => clk, rst => rst,
      m0_start => m0_start, m0_we => m0_we, m0_addr => m0_addr,
      m0_wdata => m0_wdata, m0_rdata => m0_rdata, m0_done => m0_done,
      m0_err => m0_err, m0_busy => m0_busy,
      m1_start => m1_start, m1_we => m1_we, m1_addr => m1_addr,
      m1_wdata => m1_wdata, m1_rdata => m1_rdata, m1_done => m1_done,
      m1_err => m1_err, m1_busy => m1_busy,
      switches => switches, leds => leds
    );

  -----------------------------------------------------------------------------
  -- Sequencer: walks through the test phases
  -----------------------------------------------------------------------------
  sequencer : process
    procedure run_phase(p : phase_t) is
    begin
      report "========== PHASE " & phase_t'image(p) & " ==========";
      phase <= p;
      wait until c0_at = p and c1_at = p;
      wait for 4 * CLK_PERIOD;              -- small gap, easier to read
    end procedure;
  begin
    rst <= '1';
    wait for 5 * CLK_PERIOD;
    wait until rising_edge(clk);
    rst <= '0';
    wait for 3 * CLK_PERIOD;

    run_phase(M0_ALONE);
    run_phase(M1_ALONE);
    run_phase(CONTENTION);
    run_phase(M0_SEND_MSG);
    run_phase(M1_READ_MSG);
    run_phase(SLOW_GPIO);
    run_phase(BUS_ERROR);
    run_phase(FINISHED);

    report "==================================================";
    if errors0 + errors1 = 0 then
      report "TEST PASSED: all bus transfers are correct";
    else
      report "TEST FAILED: " & integer'image(errors0 + errors1) & " error(s)"
        severity error;
    end if;
    report "==================================================";
    sim_done <= true;
    wait for CLK_PERIOD;
    stop;                                   -- pause ModelSim, keep the waves
    wait;
  end process;

  -----------------------------------------------------------------------------
  -- CPU 0: drives master 0
  -----------------------------------------------------------------------------
  cpu0 : process
    variable errs : natural := 0;
    variable d    : data_t;

    procedure sync(p : phase_t) is
    begin
      if phase /= p then
        wait until phase = p;
      end if;
    end procedure;

    procedure wr(a : addr_t; v : data_t; expect_err : boolean := false) is
    begin
      bus_xfer(clk, m0_start, m0_we, m0_addr, m0_wdata, m0_done, m0_err,
               m0_rdata, "M0", true, a, v, expect_err, d, errs);
    end procedure;

    procedure rd(a : addr_t; expected : data_t; expect_err : boolean := false) is
    begin
      bus_xfer(clk, m0_start, m0_we, m0_addr, m0_wdata, m0_done, m0_err,
               m0_rdata, "M0", false, a, expected, expect_err, d, errs);
    end procedure;

    constant MSG : string := "HELLO";
  begin
    -- M0_ALONE: write and read back RAM0
    sync(M0_ALONE);
    wr(x"05", x"11");
    wr(x"06", x"22");
    rd(x"05", x"11");
    rd(x"06", x"22");
    c0_at <= M0_ALONE;

    -- M1_ALONE: nothing to do
    sync(M1_ALONE);
    c0_at <= M1_ALONE;

    -- CONTENTION: back-to-back writes to RAM0 while M1 does the same
    sync(CONTENTION);
    for i in 0 to 3 loop
      wr(add(x"10", i), std_logic_vector(to_unsigned(16#A0# + i, 8)));
    end loop;
    for i in 0 to 3 loop
      rd(add(x"10", i), std_logic_vector(to_unsigned(16#A0# + i, 8)));
    end loop;
    c0_at <= CONTENTION;

    -- M0_SEND_MSG: write "HELLO" into RAM1 (shared mailbox at 0x60)
    sync(M0_SEND_MSG);
    report "M0 sends the message """ & MSG & """ to M1 through RAM1";
    for i in MSG'range loop
      wr(add(x"60", i - 1),
         std_logic_vector(to_unsigned(character'pos(MSG(i)), 8)));
    end loop;
    c0_at <= M0_SEND_MSG;

    -- M1_READ_MSG: nothing to do
    sync(M1_READ_MSG);
    c0_at <= M1_READ_MSG;

    -- SLOW_GPIO: light the LEDs (slave with 2 wait states)
    sync(SLOW_GPIO);
    wr(x"80", x"5A");
    assert leds = x"5A" report "LEDs should be 0x5A" severity error;
    wr(x"80", x"A5");
    assert leds = x"A5" report "LEDs should be 0xA5" severity error;
    rd(x"80", x"A5");
    rd(x"83", x"B5");                       -- ID register
    c0_at <= SLOW_GPIO;

    -- BUS_ERROR: write to an unmapped address, then a normal access
    sync(BUS_ERROR);
    wr(x"C0", x"FF", expect_err => true);
    rd(x"05", x"11");                       -- bus still works after an error
    c0_at <= BUS_ERROR;

    sync(FINISHED);
    errors0 <= errs;
    c0_at   <= FINISHED;
    wait;
  end process;

  -----------------------------------------------------------------------------
  -- CPU 1: drives master 1
  -----------------------------------------------------------------------------
  cpu1 : process
    variable errs : natural := 0;
    variable d    : data_t;
    variable rx_msg : string(1 to 5);

    procedure sync(p : phase_t) is
    begin
      if phase /= p then
        wait until phase = p;
      end if;
    end procedure;

    procedure wr(a : addr_t; v : data_t; expect_err : boolean := false) is
    begin
      bus_xfer(clk, m1_start, m1_we, m1_addr, m1_wdata, m1_done, m1_err,
               m1_rdata, "M1", true, a, v, expect_err, d, errs);
    end procedure;

    procedure rd(a : addr_t; expected : data_t; expect_err : boolean := false) is
    begin
      bus_xfer(clk, m1_start, m1_we, m1_addr, m1_wdata, m1_done, m1_err,
               m1_rdata, "M1", false, a, expected, expect_err, d, errs);
    end procedure;

    constant MSG : string := "HELLO";
  begin
    -- M0_ALONE: nothing to do
    sync(M0_ALONE);
    c1_at <= M0_ALONE;

    -- M1_ALONE: write and read back RAM1 (1 wait state)
    sync(M1_ALONE);
    wr(x"45", x"A5");
    wr(x"46", x"5A");
    rd(x"45", x"A5");
    rd(x"46", x"5A");
    c1_at <= M1_ALONE;

    -- CONTENTION: back-to-back writes to RAM1 while M0 uses RAM0
    sync(CONTENTION);
    for i in 0 to 3 loop
      wr(add(x"50", i), std_logic_vector(to_unsigned(16#B0# + i, 8)));
    end loop;
    for i in 0 to 3 loop
      rd(add(x"50", i), std_logic_vector(to_unsigned(16#B0# + i, 8)));
    end loop;
    c1_at <= CONTENTION;

    -- M0_SEND_MSG: nothing to do
    sync(M0_SEND_MSG);
    c1_at <= M0_SEND_MSG;

    -- M1_READ_MSG: read the message written by M0
    sync(M1_READ_MSG);
    for i in MSG'range loop
      rd(add(x"60", i - 1),
         std_logic_vector(to_unsigned(character'pos(MSG(i)), 8)));
      rx_msg(i) := to_char(d);
    end loop;
    report "M1 received the message """ & rx_msg & """ from M0";
    c1_at <= M1_READ_MSG;

    -- SLOW_GPIO: read the switches and use the scratch register
    sync(SLOW_GPIO);
    rd(x"81", x"3C");                       -- switches
    wr(x"82", x"77");                       -- scratch
    rd(x"82", x"77");
    c1_at <= SLOW_GPIO;

    -- BUS_ERROR: read an unmapped address, then a normal access
    sync(BUS_ERROR);
    rd(x"FF", x"00", expect_err => true);
    rd(x"45", x"A5");
    c1_at <= BUS_ERROR;

    sync(FINISHED);
    errors1 <= errs;
    c1_at   <= FINISHED;
    wait;
  end process;

  -----------------------------------------------------------------------------
  -- Watchdog: stops the simulation if something hangs
  -----------------------------------------------------------------------------
  watchdog : process
  begin
    wait until sim_done for 100 us;
    assert sim_done report "TIMEOUT: simulation is stuck" severity failure;
    wait;
  end process;

end architecture sim;
