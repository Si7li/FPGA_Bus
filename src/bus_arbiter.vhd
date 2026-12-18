library ieee;
use ieee.std_logic_1164.all;

entity bus_arbiter is
  generic (
    N : positive := 2
  );
  port (
    clk   : in  std_logic;
    rst   : in  std_logic;
    req   : in  std_logic_vector(N-1 downto 0);
    gnt   : out std_logic_vector(N-1 downto 0);
    owner : out natural range 0 to N-1;   -- index of the master that owns the bus
    busy  : out std_logic                 -- '1' when some master owns the bus
  );
end entity bus_arbiter;

architecture rtl of bus_arbiter is
  signal owner_r : natural range 0 to N-1 := N-1;
  signal busy_r  : std_logic := '0';
begin

  process (clk)
    variable idx   : natural range 0 to N-1;
    variable found : boolean;
  begin
    if rising_edge(clk) then
      if rst = '1' then
        busy_r  <= '0';
        owner_r <= N-1;            -- so that master 0 has priority first
      elsif busy_r = '1' and req(owner_r) = '1' then
        null;                      -- current owner keeps the bus
      else
        -- bus is free: search the next requester, starting after last owner
        found  := false;
        busy_r <= '0';
        for i in 1 to N loop
          idx := (owner_r + i) mod N;
          if not found and req(idx) = '1' then
            owner_r <= idx;
            busy_r  <= '1';
            found   := true;
          end if;
        end loop;
      end if;
    end if;
  end process;

  gen_gnt : for i in 0 to N-1 generate
    gnt(i) <= '1' when busy_r = '1' and owner_r = i else '0';
  end generate;

  owner <= owner_r;
  busy  <= busy_r;

end architecture rtl;
