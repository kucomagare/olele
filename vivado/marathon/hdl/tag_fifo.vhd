library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

library work;
use work.dsp_pkg.all;

entity tag_fifo is
  port (
    i_aclk    : in std_logic;   -- PL clock
    i_aresetn : in std_logic;   -- reset, active low
    i_push    : in std_logic;   -- write i_din
    i_din     : in t_tag;       -- tag to store
    i_pop     : in std_logic;   -- remove the oldest tag
    o_head    : out t_tag;      -- oldest tag
    o_full    : out std_logic;  -- no room left
    o_empty   : out std_logic   -- nothing stored
    );
end tag_fifo;

architecture rtl of tag_fifo is

  type t_mem is array (0 to TAG_DEPTH-1) of t_tag;

  signal mem     : t_mem;
  signal wr_ptr  : integer range 0 to TAG_DEPTH-1;
  signal rd_ptr  : integer range 0 to TAG_DEPTH-1;
  signal count   : integer range 0 to TAG_DEPTH;
  signal full    : std_logic;
  signal empty   : std_logic;
  signal do_push : std_logic;
  signal do_pop  : std_logic;

begin
  o_full  <= full;
  o_empty <= empty;
  o_head  <= mem(rd_ptr);
  
  full    <= '1' when count = TAG_DEPTH            else '0';
  empty   <= '1' when count = 0                    else '0';
  do_push <= '1' when i_push = '1' and full  = '0' else '0';
  do_pop  <= '1' when i_pop  = '1' and empty = '0' else '0';

  process (i_aclk)
  begin
    if rising_edge(i_aclk) then
      if i_aresetn = '0' then
        wr_ptr <= 0; 
      else
        if do_push = '1' then
          mem(wr_ptr) <= i_din;
          if wr_ptr = TAG_DEPTH-1 then
            wr_ptr <= 0;
          else
            wr_ptr <= wr_ptr + 1;
          end if;
        end if;
      end if;
    end if;
  end process;


  process (i_aclk)
  begin
    if rising_edge(i_aclk) then
      if i_aresetn = '0' then
        rd_ptr <= 0; 
      else
        if do_pop = '1' then
          if rd_ptr = TAG_DEPTH-1 then
            rd_ptr <= 0;
          else
            rd_ptr <= rd_ptr + 1;
          end if;
        end if;
      end if;
    end if;
  end process;

  
  process (i_aclk)
  begin
    if rising_edge(i_aclk) then
      if i_aresetn = '0' then
        count  <= 0; 
      else
        if do_push = '1'    and do_pop = '0' then
          count <= count + 1;
        elsif do_push = '0' and do_pop = '1' then
          count <= count - 1;
        end if; 
      end if; 
    end if;
  end process;
  

end rtl;
