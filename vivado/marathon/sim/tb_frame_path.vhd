-- decode -> 1-register channels -> pack, tags through tag_fifo, random stalls.
-- Run: xelab tb_frame_path -s p [-generic_top "BITS=12" -generic_top "SWAP=1"]
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use ieee.math_real.all;
use std.env.all;
library work;
use work.axil_pkg.all;
use work.dsp_pkg.all;

entity tb_frame_path is
  generic (BITS : integer := 24; SWAP : integer := 0; F : integer := 1000);
end;

architecture s of tb_frame_path is
  signal clk, rstn : std_logic := '0';
  signal swap_s    : std_logic := '0';
  signal in_m      : t_axis_m2s := AXIS_M2S_IDLE;
  signal in_s      : t_axis_s2m;
  signal out_m     : t_axis_m2s;
  signal out_s     : t_axis_s2m := (tready => '0');
  signal d1, d2    : t_sample_m2s;           -- decode -> channel
  signal r1, r2    : t_sample_s2m;           -- channel ready back to decode
  signal c1, c2    : t_sample_m2s;           -- channel -> pack
  signal p1, p2    : t_sample_s2m;           -- pack ready back to channel
  signal full, empty, push, pop : std_logic;
  signal tag, head : t_tag;
  signal nout      : integer := 0;

  function word_k (k : integer) return std_logic_vector is
    variable f : integer := k / 3;
    variable c : integer := k mod 3;
  begin
    if c = 0 then return std_logic_vector(to_unsigned(f, 32)) or x"A5000000"; end if;
    return std_logic_vector(to_unsigned((f*1103515 + c*7919 + 12345) mod 2147483647, 32));
  end;

  -- what the path should return: sample bits kept, upper bits cleared
  function expect (k : integer) return std_logic_vector is
    variable w : std_logic_vector(31 downto 0) := word_k(k);
    variable m : unsigned(31 downto 0) := (others => '0');
  begin
    if k mod 3 = 0 then return w; end if;
    for i in 0 to BITS-1 loop m(i) := '1'; end loop;
    if SWAP = 1 then
      return bswap32(std_logic_vector(unsigned(bswap32(w)) and m));
    end if;
    return std_logic_vector(unsigned(w) and m);
  end;

  -- one-register pass-through, ready independent of valid
  component chan is
    port (clk, rstn : in std_logic; i_s : in t_sample_m2s; o_r : out t_sample_s2m;
          o_s : out t_sample_m2s; i_r : in t_sample_s2m);
  end component;
begin
  clk    <= not clk after 10 ns;
  swap_s <= '1' when SWAP = 1 else '0';
  process begin wait for 65 ns; rstn <= '1'; wait; end process;

  dec : entity work.frame_decode
    port map (i_aclk => clk, i_aresetn => rstn, i_swap => swap_s, i_bits => BITS,
              i_axis => in_m, o_axis => in_s,
              o_ch1 => d1, i_ch1 => r1, o_ch2 => d2, i_ch2 => r2,
              i_fifo_full => full, o_push => push, o_tag => tag);

  fifo : entity work.tag_fifo
    port map (i_aclk => clk, i_aresetn => rstn, i_push => push, i_din => tag,
              i_pop => pop, o_head => head, o_full => full, o_empty => empty);

  pk : entity work.frame_pack
    port map (i_aclk => clk, i_aresetn => rstn, i_swap => swap_s, i_bits => BITS,
              i_head => head, i_empty => empty, o_pop => pop,
              i_ch1 => c1, o_ch1 => p1, i_ch2 => c2, o_ch2 => p2,
              o_axis => out_m, i_axis => out_s);

  -- pass-through channels
  ch : for i in 1 to 2 generate
    signal busy : std_logic := '0';
    signal dat  : signed(SAMPLE_W-1 downto 0);
  begin
    process (clk) begin
      if rising_edge(clk) then
        if rstn = '0' then busy <= '0';
        elsif busy = '0' then
          if (i = 1 and d1.valid = '1') or (i = 2 and d2.valid = '1') then
            busy <= '1';
            if i = 1 then dat <= d1.data; else dat <= d2.data; end if;
          end if;
        elsif (i = 1 and p1.ready = '1') or (i = 2 and p2.ready = '1') then
          busy <= '0';
        end if;
      end if;
    end process;
    g1 : if i = 1 generate
      r1.ready <= not busy; c1.valid <= busy; c1.data <= dat;
    end generate;
    g2 : if i = 2 generate
      r2.ready <= not busy; c2.valid <= busy; c2.data <= dat;
    end generate;
  end generate;

  -- stimulus
  process (clk)
    variable s1, s2 : positive := 11;
    variable r : real;
    variable k : integer := 0;
    variable acc : boolean;
  begin
    if rising_edge(clk) and rstn = '1' then
      acc := in_m.tvalid = '1' and in_s.tready = '1';
      if acc then k := k + 1; end if;
      if k >= 3*F then
        in_m.tvalid <= '0';
      elsif acc or in_m.tvalid = '0' then
        uniform(s1, s2, r);
        if r < 0.7 then
          in_m.tvalid <= '1';
          in_m.tdata  <= word_k(k);
          if k mod 3 = 2 and (k / 3) mod 8 = 7 then in_m.tlast <= '1';
          else in_m.tlast <= '0'; end if;
        else
          in_m.tvalid <= '0';
        end if;
      end if;
    end if;
  end process;

  -- random output back-pressure
  process (clk)
    variable s1, s2 : positive := 3;
    variable r : real;
  begin
    if rising_edge(clk) then
      uniform(s1, s2, r);
      if r < 0.6 then out_s.tready <= '1'; else out_s.tready <= '0'; end if;
    end if;
  end process;

  -- output checker, and a hold check on the output stream
  process (clk)
    variable held : boolean := false;
    variable hd   : std_logic_vector(31 downto 0);
  begin
    if rising_edge(clk) and rstn = '1' then
      if held then
        assert out_m.tvalid = '1' and out_m.tdata = hd
          report "output changed before it was accepted" severity failure;
      end if;
      if out_m.tvalid = '1' and out_s.tready = '1' then
        assert out_m.tdata = expect(nout)
          report "word " & integer'image(nout) & " wrong" severity failure;
        assert (out_m.tlast = '1') = (nout mod 3 = 2 and (nout / 3) mod 8 = 7)
          report "tlast " & integer'image(nout) & " wrong" severity failure;
        nout <= nout + 1;
        held := false;
      elsif out_m.tvalid = '1' then
        held := true; hd := out_m.tdata;
      end if;
    end if;
  end process;

  process begin
    wait until nout = 3*F;
    report "PASS frames=" & integer'image(F) & " bits=" & integer'image(BITS) &
           " swap=" & integer'image(SWAP);
    finish;
  end process;

  process begin
    wait for 50 ms;
    report "TIMEOUT nout=" & integer'image(nout) severity failure;
  end process;
end;
