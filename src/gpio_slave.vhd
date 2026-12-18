library ieee;
use ieee.std_logic_1164.all;
use work.bus_pkg.all;

entity gpio_slave is
  generic (
    WAIT_STATES : natural := 2
  );
  port (
    clk      : in  std_logic;
    rst      : in  std_logic;
    sel      : in  std_logic;
    we       : in  std_logic;
    addr     : in  addr_t;
    wdata    : in  data_t;
    rdata    : out data_t;
    ready    : out std_logic;
    -- external pins
    leds     : out data_t;
    switches : in  data_t
  );
end entity gpio_slave;

architecture rtl of gpio_slave is
  constant ID_VALUE : data_t := x"B5";

  signal led_r     : data_t    := (others => '0');
  signal scratch_r : data_t    := (others => '0');
  signal cnt       : natural range 0 to WAIT_STATES := 0;
  signal ready_r   : std_logic := '0';
  signal rdata_r   : data_t    := (others => '0');
begin

  process (clk)
  begin
    if rising_edge(clk) then
      ready_r <= '0';
      if rst = '1' then
        led_r     <= (others => '0');
        scratch_r <= (others => '0');
        rdata_r   <= (others => '0');
        cnt       <= 0;
      elsif sel = '1' and ready_r = '0' then
        if cnt = WAIT_STATES then
          cnt     <= 0;
          ready_r <= '1';
          if we = '1' then
            case addr(1 downto 0) is
              when "00"   => led_r     <= wdata;
              when "10"   => scratch_r <= wdata;
              when others => null;    -- read-only registers
            end case;
          else
            case addr(1 downto 0) is
              when "00"   => rdata_r <= led_r;
              when "01"   => rdata_r <= switches;
              when "10"   => rdata_r <= scratch_r;
              when others => rdata_r <= ID_VALUE;
            end case;
          end if;
        else
          cnt <= cnt + 1;
        end if;
      else
        cnt <= 0;
      end if;
    end if;
  end process;

  ready <= ready_r;
  rdata <= rdata_r;
  leds  <= led_r;

end architecture rtl;
