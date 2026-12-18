library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

package bus_pkg is

  -- Bus widths
  constant ADDR_W    : integer := 8;   -- 256 addresses
  constant DATA_W    : integer := 8;   -- 8-bit data

  -- Number of masters and slaves on the bus
  constant N_MASTERS : integer := 2;
  constant N_SLAVES  : integer := 3;

  subtype addr_t is std_logic_vector(ADDR_W-1 downto 0);
  subtype data_t is std_logic_vector(DATA_W-1 downto 0);

  type addr_array is array (natural range <>) of addr_t;
  type data_array is array (natural range <>) of data_t;

  -----------------------------------------------------------------------------
  -- Memory map (decoded on the 2 upper address bits)
  --   0x00 - 0x3F : slave 0 = RAM0 (64 bytes, 0 wait state)
  --   0x40 - 0x7F : slave 1 = RAM1 (64 bytes, 1 wait state)
  --   0x80 - 0xBF : slave 2 = GPIO (LEDs / switches, 2 wait states)
  --   0xC0 - 0xFF : unmapped -> BUS ERROR
  -----------------------------------------------------------------------------
  constant SLAVE_RAM0  : integer := 0;
  constant SLAVE_RAM1  : integer := 1;
  constant SLAVE_GPIO  : integer := 2;
  constant NO_SLAVE    : integer := N_SLAVES;  -- "unmapped" region index

  -- Address decoder: returns the slave index for an address
  function addr_decode(a : addr_t) return natural;

end package bus_pkg;

package body bus_pkg is

  function addr_decode(a : addr_t) return natural is
  begin
    case a(7 downto 6) is
      when "00"   => return SLAVE_RAM0;
      when "01"   => return SLAVE_RAM1;
      when "10"   => return SLAVE_GPIO;
      when others => return NO_SLAVE;
    end case;
  end function;

end package body bus_pkg;
