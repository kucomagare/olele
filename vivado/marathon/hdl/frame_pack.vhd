library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

library work;
use work.axil_pkg.all;
use work.dsp_pkg.all;

entity frame_pack is
  port (
    i_aclk      : in  std_logic;                    -- PL clock
    i_aresetn   : in  std_logic;                    -- reset, active low
    i_swap      : in  std_logic;                    -- 1 = byte-swap samples
    i_bits      : in  integer range 8 to SAMPLE_W;  -- ADC resolution in bits
    -- from tag_fifo
    i_head      : in  t_tag;                        -- oldest tag in the FIFO
    i_empty     : in  std_logic;                    -- no tag available
    o_pop       : out std_logic;                    -- remove the oldest tag
    -- from the channels
    i_ch1       : in  t_sample_m2s;                 -- sample from channel 1
    o_ch1       : out t_sample_s2m;                 -- ready to channel 1
    i_ch2       : in  t_sample_m2s;                 -- sample from channel 2
    o_ch2       : out t_sample_s2m;                 -- ready to channel 2
    -- to DMA S2MM
    o_axis      : out t_axis_m2s;                   -- outgoing words
    i_axis      : in  t_axis_s2m                    -- tready from the receiver
    );
end frame_pack;

architecture rtl of frame_pack is
  
  signal slot     : integer range 0 to 2;
  signal valid_s  : std_logic;
  signal transfer : std_logic;
  -- ADC code of thecurrent channel
  signal code     : std_logic_vector(DATA_W-1 downto 0);
  
begin
  o_axis.tvalid <= valid_s;
  o_axis.tlast  <= '1' when slot = 2 and i_head.tlast = '1' else '0';
  o_ch1.ready   <= '1' when slot = 1 and transfer     = '1' else '0';
  o_ch2.ready   <= '1' when slot = 2 and transfer     = '1' else '0';
  o_pop         <= '1' when slot = 2 and transfer     = '1' else '0';    

  process (slot ,i_head.timestamp, i_swap, code )
  begin
    if slot = 0 then
      o_axis.tdata <= i_head.timestamp;
    elsif i_swap = '1' then
      o_axis.tdata <= bswap32(code);
    else
      o_axis.tdata <= code;
    end if;
  end process;
  
  valid_s  <= '1' when (slot = 0 and i_empty     = '0') or
                       (slot = 1 and i_ch1.valid = '1') or
                       (slot = 2 and i_ch2.valid = '1') else '0';

  transfer <= '1' when valid_s = '1' and i_axis.tready = '1' else '0';

  code     <= from_centred(i_ch1.data, i_bits) when slot = 1 else
              from_centred(i_ch2.data, i_bits);

  process (i_aclk)
  begin
    if rising_edge(i_aclk) then
      if i_aresetn = '0' then
        slot <= 0;
      elsif transfer = '1' then
        if slot = 2 then
          slot <= 0;
        else
          slot <= slot + 1;
        end if;   
      end if;
    end if;
  end process;
  
end rtl;

