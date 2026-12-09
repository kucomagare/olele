-- frame_decode + tag_fifo with random stalls; checks samples, tags and order.
-- Run: xelab tb_frame_decode -s s [-generic_top "BITS=12" -generic_top "SWAP=1"]
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use ieee.math_real.all;
use std.env.all;
library work;
use work.axil_pkg.all;
use work.dsp_pkg.all;

entity tb_frame_decode is
  generic (BITS : integer := 24; SWAP : integer := 0; F : integer := 1000);
end;

architecture s of tb_frame_decode is
  signal clk, rstn : std_logic := '0';
  signal axis_m    : t_axis_m2s := AXIS_M2S_IDLE;
  signal axis_s    : t_axis_s2m;
  signal ch1, ch2  : t_sample_m2s;
  signal rdy1, rdy2 : t_sample_s2m := (ready => '0');
  signal full, empty, push, pop : std_logic;
  signal tag, head : t_tag;
  signal swap_s    : std_logic := '0';
  signal n1, n2, nt : integer := 0;

  function ts_word (f : integer) return std_logic_vector is
  begin
    return std_logic_vector(to_unsigned(f, 32)) or x"A5000000";
  end;

  function smp_word (f, c : integer) return std_logic_vector is
  begin
    return std_logic_vector(to_unsigned((f*1103515 + c*7919 + 12345) mod 2147483647, 32));
  end;

  function word_k (k : integer) return std_logic_vector is
    variable f : integer := k / 3;
    variable c : integer := k mod 3;
  begin
    if c = 0 then return ts_word(f); else return smp_word(f, c); end if;
  end;

  function expect (w : std_logic_vector(31 downto 0)) return signed is
  begin
    if SWAP = 1 then return to_centred(bswap32(w), BITS);
    else return to_centred(w, BITS); end if;
  end;
begin
  clk    <= not clk after 10 ns;
  swap_s <= '1' when SWAP = 1 else '0';

  dut : entity work.frame_decode
    port map (i_aclk => clk, i_aresetn => rstn, i_swap => swap_s, i_bits => BITS,
              i_axis => axis_m, o_axis => axis_s,
              o_ch1 => ch1, i_ch1 => rdy1, o_ch2 => ch2, i_ch2 => rdy2,
              i_fifo_full => full, o_push => push, o_tag => tag);

  fifo : entity work.tag_fifo
    port map (i_aclk => clk, i_aresetn => rstn, i_push => push, i_din => tag,
              i_pop => pop, o_head => head, o_full => full, o_empty => empty);

  -- reset
  process begin
    wait for 65 ns; rstn <= '1'; wait;
  end process;

  -- stimulus: random tvalid gaps, hold until accepted
  process (clk)
    variable s1, s2 : positive := 11;
    variable r : real;
    variable k : integer := 0;
    variable acc : boolean;
  begin
    if rising_edge(clk) and rstn = '1' then
      acc := axis_m.tvalid = '1' and axis_s.tready = '1';
      if acc then k := k + 1; end if;
      if k >= 3*F then
        axis_m.tvalid <= '0';
      elsif acc or axis_m.tvalid = '0' then
        uniform(s1, s2, r);
        if r < 0.7 then
          axis_m.tvalid <= '1';
          axis_m.tdata  <= word_k(k);
          if k mod 3 = 2 and (k / 3) mod 8 = 7 then axis_m.tlast <= '1';
          else axis_m.tlast <= '0'; end if;
        else
          axis_m.tvalid <= '0';
        end if;
      end if;
    end if;
  end process;

  -- random channel ready and slow FIFO pop
  process (clk)
    variable s1, s2 : positive := 5;
    variable r : real;
  begin
    if rising_edge(clk) then
      uniform(s1, s2, r); if r < 0.5 then rdy1.ready <= '1'; else rdy1.ready <= '0'; end if;
      uniform(s1, s2, r); if r < 0.5 then rdy2.ready <= '1'; else rdy2.ready <= '0'; end if;
      uniform(s1, s2, r); if r < 0.3 then pop <= '1'; else pop <= '0'; end if;
    end if;
  end process;

  -- monitor
  process (clk)
  begin
    if rising_edge(clk) and rstn = '1' then
      if push = '1' then
        assert full = '0' report "push while FIFO full" severity failure;
      end if;
      if ch1.valid = '1' and rdy1.ready = '1' then
        assert ch1.data = expect(smp_word(n1, 1))
          report "ch1 sample " & integer'image(n1) & " wrong" severity failure;
        n1 <= n1 + 1;
      end if;
      if ch2.valid = '1' and rdy2.ready = '1' then
        assert ch2.data = expect(smp_word(n2, 2))
          report "ch2 sample " & integer'image(n2) & " wrong" severity failure;
        n2 <= n2 + 1;
      end if;
      if pop = '1' and empty = '0' then
        assert head.timestamp = ts_word(nt)
          report "timestamp " & integer'image(nt) & " wrong" severity failure;
        assert (head.tlast = '1') = (nt mod 8 = 7)
          report "tlast " & integer'image(nt) & " wrong" severity failure;
        nt <= nt + 1;
      end if;
    end if;
  end process;

  process begin
    wait until nt = F;
    assert n1 = F and n2 = F report "channel count wrong" severity failure;
    report "PASS frames=" & integer'image(F) & " bits=" & integer'image(BITS) &
           " swap=" & integer'image(SWAP);
    finish;
  end process;

  process begin
    wait for 50 ms;
    report "TIMEOUT n1=" & integer'image(n1) & " n2=" & integer'image(n2) &
           " nt=" & integer'image(nt) severity failure;
  end process;
end;
