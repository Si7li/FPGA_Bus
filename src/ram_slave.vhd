library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.bus_pkg.all;

entity ram_slave is
  generic (
    ADDR_BITS   : positive := 6;      -- 2**6 = 64 bytes
    WAIT_STATES : natural  := 0       -- extra clocks before answering
  );
  port (
    clk   : in  std_logic;
    rst   : in  std_logic;
    sel   : in  std_logic;            -- this slave is addressed
    we    : in  std_logic;
    addr  : in  addr_t;
    wdata : in  data_t;
    rdata : out data_t;
    ready : out std_logic
  );
end entity ram_slave;

architecture rtl of ram_slave is
  type mem_t is array (0 to 2**ADDR_BITS-1) of data_t;
  signal mem     : mem_t := (others => (others => '0'));
  signal cnt     : natural range 0 to WAIT_STATES := 0;
  signal ready_r : std_logic := '0';
  signal rdata_r : data_t    := (others => '0');
begin

  process (clk)
    variable idx : natural range 0 to 2**ADDR_BITS-1;
  begin
    if rising_edge(clk) then
      ready_r <= '0';
      if rst = '1' then
        cnt     <= 0;
        rdata_r <= (others => '0');
      elsif sel = '1' and ready_r = '0' then
        if cnt = WAIT_STATES then
          -- perform the access and answer
          cnt     <= 0;
          ready_r <= '1';
          idx     := to_integer(unsigned(addr(ADDR_BITS-1 downto 0)));
          if we = '1' then
            mem(idx) <= wdata;
          else
            rdata_r  <= mem(idx);
          end if;
        else
          cnt <= cnt + 1;             -- wait state
        end if;
      else
        cnt <= 0;
      end if;
    end if;
  end process;

  ready <= ready_r;
  rdata <= rdata_r;

end architecture rtl;
