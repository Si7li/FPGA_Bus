library ieee;
use ieee.std_logic_1164.all;
use work.bus_pkg.all;

entity bus_master is
  port (
    clk       : in  std_logic;
    rst       : in  std_logic;
    -- user side (command interface)
    start     : in  std_logic;            -- 1-clock pulse: begin a transfer
    we        : in  std_logic;            -- '1' = write, '0' = read
    addr      : in  addr_t;
    wdata     : in  data_t;
    rdata     : out data_t;               -- read result
    done      : out std_logic;            -- 1-clock pulse: transfer finished
    err       : out std_logic;            -- '1' if the last transfer failed
    busy      : out std_logic;            -- '1' while a transfer is running
    -- bus side
    req       : out std_logic;            -- request the bus
    gnt       : in  std_logic;            -- bus granted by the arbiter
    valid     : out std_logic;            -- address/data on the bus are valid
    bus_we    : out std_logic;
    bus_addr  : out addr_t;
    bus_wdata : out data_t;
    ready     : in  std_logic;            -- slave has completed the transfer
    bus_err   : in  std_logic;            -- slave/decoder reports an error
    bus_rdata : in  data_t
  );
end entity bus_master;

architecture rtl of bus_master is
  type state_t is (IDLE, REQUEST, TRANSFER);
  signal state   : state_t   := IDLE;

  signal we_r    : std_logic := '0';
  signal addr_r  : addr_t    := (others => '0');
  signal wdata_r : data_t    := (others => '0');
  signal rdata_r : data_t    := (others => '0');
  signal req_r   : std_logic := '0';
  signal valid_r : std_logic := '0';
  signal done_r  : std_logic := '0';
  signal err_r   : std_logic := '0';
begin

  process (clk)
  begin
    if rising_edge(clk) then
      done_r <= '0';                      -- default: done is a single pulse
      if rst = '1' then
        state   <= IDLE;
        req_r   <= '0';
        valid_r <= '0';
        err_r   <= '0';
        rdata_r <= (others => '0');
      else
        case state is

          when IDLE =>
            if start = '1' then
              we_r    <= we;              -- latch the command
              addr_r  <= addr;
              wdata_r <= wdata;
              req_r   <= '1';             -- ask the arbiter for the bus
              state   <= REQUEST;
            end if;

          when REQUEST =>
            if gnt = '1' then             -- we own the bus
              valid_r <= '1';             -- drive the transfer
              state   <= TRANSFER;
            end if;

          when TRANSFER =>
            if ready = '1' then           -- slave answered
              if we_r = '0' then
                rdata_r <= bus_rdata;
              end if;
              err_r   <= bus_err;
              valid_r <= '0';
              req_r   <= '0';             -- release the bus
              done_r  <= '1';
              state   <= IDLE;
            end if;

        end case;
      end if;
    end if;
  end process;

  -- outputs
  rdata     <= rdata_r;
  done      <= done_r;
  err       <= err_r;
  busy      <= '0' when state = IDLE else '1';
  req       <= req_r;
  valid     <= valid_r;
  bus_we    <= we_r;
  bus_addr  <= addr_r;
  bus_wdata <= wdata_r;

end architecture rtl;
