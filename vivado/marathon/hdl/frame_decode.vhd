library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

library work;
use work.axil_pkg.all;
use work.dsp_pkg.all;

entity frame_decode is
  port (
    i_aclk      : in  std_logic;              -- PL clock
    i_aresetn   : in  std_logic;              -- reset, active low
    
    i_swap      : in  std_logic;              -- 1 = byte-swap samples
    i_bits      : in  integer range 8 to 24;  -- ADC resolution in bits
    
    i_axis      : in  t_axis_m2s;             -- incoming words
    o_axis      : out t_axis_s2m;             -- tready for incoming words
    
    o_ch1       : out t_sample_m2s;           -- centred sample to channel 1
    i_ch1       : in  t_sample_s2m;           -- channel 1 can accept
    o_ch2       : out t_sample_m2s;           -- centred sample to channel 2
    i_ch2       : in  t_sample_s2m;           -- channel 2 can accept
    
    i_fifo_full : in  std_logic;              -- tag FIFO full, stop input
    o_push      : out std_logic;              -- write o_tag into the FIFO
    o_tag       : out t_tag;                  -- timestamp + tlast of this frame
    o_slot      : out integer range 0 to 2    -- next word: 0=ts, 1=ch1, 2=ch2
    );
end frame_decode;

architecture rtl of frame_decode is
  
  signal slot      : integer          range 0 to 2;
  signal timestamp : std_logic_vector(TIMESTAMP_W-1 downto 0);
  signal native    : std_logic_vector(DATA_W-1      downto 0);
  signal sample    : signed          (SAMPLE_W-1    downto 0);
  signal tready_s  : std_logic;
  signal beat      : std_logic;

begin
  o_axis.tready   <= tready_s;
  o_ch1.data      <= sample;
  o_ch2.data      <= sample;
  o_ch1.valid     <= '1' when (i_axis.tvalid = '1' and slot = 1 and i_fifo_full = '0') else '0';
  o_ch2.valid     <= '1' when (i_axis.tvalid = '1' and slot = 2 and i_fifo_full = '0') else '0';
  o_push          <= '1' when (beat          = '1' and slot = 2                      ) else '0';
  o_tag.timestamp <= timestamp;
  o_tag.tlast     <= i_axis.tlast;
  o_slot          <= slot;
  
  native   <= bswap32(i_axis.tdata) when i_swap = '1' else i_axis.tdata;
  sample   <= to_centred(native,i_bits);
  tready_s <= '1' when i_aresetn   = '1' and
                       i_fifo_full = '0' and
                      ((slot = 0)                       or
                       (slot = 1 and i_ch1.ready = '1') or
                       (slot = 2 and i_ch2.ready = '1')
                      ) else '0';
  beat     <= '1' when i_axis.tvalid = '1' and tready_s = '1' else '0';

  process (i_aclk)
  begin
    if rising_edge(i_aclk) then
      if i_aresetn = '0' then
        slot <= 0;
      else
        if beat = '1' then
          if slot = 2 or i_axis.tlast = '1' then
            slot <= 0;
          else
            slot <= slot + 1;
          end if; 
        end if;
      end if;
    end if;
  end process;

  process (i_aclk)
  begin
    if rising_edge(i_aclk) then
      if i_aresetn = '0' then
        timestamp <= (others => '0');
      else
        if beat = '1' and slot = 0 then
          timestamp <= i_axis.tdata;
        end if;
      end if;
    end if;
  end process; 
  
end rtl;
