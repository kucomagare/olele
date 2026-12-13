library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

library work;
use work.axil_pkg.all;
use work.dsp_pkg.all;

entity dsp_stream is
  port (
    i_aclk        : in  std_logic;                            -- PL clock, 50 MHz
    i_aresetn     : in  std_logic;                            -- reset, active low
    i_control     : in  std_logic_vector(DATA_W-1 downto 0);  -- CONTROL register, bit0 = byte swap
    i_sample_bits : in  std_logic_vector(DATA_W-1 downto 0);  -- SAMPLE_BITS register, 0 = 24
    o_status      : out std_logic_vector(DATA_W-1 downto 0);  -- debug: slot, input tvalid, output tready
    i_s_axis      : in  t_axis_m2s;                           -- words from DMA MM2S
    o_s_axis      : out t_axis_s2m;                           -- tready back to DMA MM2S
    o_m_axis      : out t_axis_m2s;                           -- words to DMA S2MM
    i_m_axis      : in  t_axis_s2m                            -- tready from DMA S2MM
  );

end dsp_stream;

architecture rtl of dsp_stream is
  signal swap  : std_logic;
  signal bits  : integer range 8 to SAMPLE_W;
  signal slot  : integer range 0 to 2;
  signal push  : std_logic;
  signal pop   : std_logic;
  signal full  : std_logic;
  signal empty : std_logic;
  signal tag   : t_tag;
  signal head  : t_tag;
  
  signal dec_ch1      : t_sample_m2s;
  signal dec_ch1_rdy  : t_sample_s2m;
  signal pack_ch1     : t_sample_m2s;
  signal pack_ch1_rdy : t_sample_s2m;
  
  signal dec_ch2      : t_sample_m2s;
  signal dec_ch2_rdy  : t_sample_s2m;
  signal pack_ch2     : t_sample_m2s;
  signal pack_ch2_rdy : t_sample_s2m;
  
begin

  o_status <= (DATA_W-1 downto 4 => '0') & i_m_axis.tready & i_s_axis.tvalid & std_logic_vector(to_unsigned(slot,2));
    
  bits <= sample_bits(i_sample_bits);
  swap <= i_control(0);
  
  dec : entity work.frame_decode
    port map (
      i_aclk      => i_aclk,
      i_aresetn   => i_aresetn,
    
      i_swap      => swap,
      i_bits      => bits,
    
      i_axis      => i_s_axis,
      o_axis      => o_s_axis,
    
      o_ch1       => dec_ch1,
      i_ch1       => dec_ch1_rdy,
      o_ch2       => dec_ch2,
      i_ch2       => dec_ch2_rdy,
    
      i_fifo_full => full,
      o_push      => push,
      o_tag       => tag,
      o_slot      => slot
    );

  
  ts_fifo : entity work.tag_fifo
    port map (
      i_aclk    => i_aclk,
      i_aresetn => i_aresetn,
      i_push    => push,
      i_din     => tag,
      i_pop     => pop,
      o_head    => head,
      o_full    => full,
      o_empty   => empty
    );
  
  
  pack : entity work.frame_pack
    port map (
      i_aclk      => i_aclk,
      i_aresetn   => i_aresetn,
      i_swap      => swap,
      i_bits      => bits,
    
      i_head      => head,
      i_empty     => empty,
      o_pop       => pop,
    
      i_ch1       => pack_ch1,
      o_ch1       => pack_ch1_rdy,
      i_ch2       => pack_ch2,
      o_ch2       => pack_ch2_rdy,
    
      o_axis      => o_m_axis,
      i_axis      => i_m_axis
    );
  
end rtl;
