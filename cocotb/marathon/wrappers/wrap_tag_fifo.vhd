-- Flat-port wrapper so cocotb can reach the record ports of tag_fifo.
library ieee;
use ieee.std_logic_1164.all;
library work;
use work.dsp_pkg.all;

entity wrap_tag_fifo is
  port (
    i_aclk, i_aresetn : in  std_logic;
    i_push            : in  std_logic;
    i_ts              : in  std_logic_vector(TIMESTAMP_W-1 downto 0);
    i_tlast           : in  std_logic;
    i_pop             : in  std_logic;
    o_ts              : out std_logic_vector(TIMESTAMP_W-1 downto 0);
    o_tlast           : out std_logic;
    o_full, o_empty   : out std_logic
  );
end wrap_tag_fifo;

architecture rtl of wrap_tag_fifo is
  signal din, head : t_tag;
begin
  din.timestamp <= i_ts;
  din.tlast     <= i_tlast;
  o_ts          <= head.timestamp;
  o_tlast       <= head.tlast;

  u : entity work.tag_fifo
    port map (i_aclk => i_aclk, i_aresetn => i_aresetn, i_push => i_push, i_din => din,
              i_pop => i_pop, o_head => head, o_full => o_full, o_empty => o_empty);
end rtl;
