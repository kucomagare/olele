library ieee; use ieee.std_logic_1164.all; use ieee.numeric_std.all; use std.env.all;
library work; use work.dsp_pkg.all;
entity tb_tag_fifo is end;
architecture s of tb_tag_fifo is
  signal clk : std_logic := '0';
  signal rstn, push, pop : std_logic := '0';
  signal din, head : t_tag;
  signal full, empty : std_logic;
begin
  clk <= not clk after 10 ns;
  dut : entity work.tag_fifo port map (clk, rstn, push, din, pop, head, full, empty);
  process
    variable s1, s2 : positive := 7;
    variable r : real;
    variable wr, rd, n, nfull, nempty, nboth : integer := 0;
    variable p, q : boolean;
    use ieee.math_real.uniform;
  begin
    din <= (timestamp => (others => '0'), tlast => '0');
    wait until falling_edge(clk); wait until falling_edge(clk); rstn <= '1';
    for i in 0 to 20000 loop
      assert (empty = '1') = (n = 0) report "empty wrong at " & integer'image(i) severity failure;
      assert (full = '1') = (n = TAG_DEPTH) report "full wrong at " & integer'image(i) severity failure;
      if n > 0 then
        assert to_integer(unsigned(head.timestamp)) = rd and (head.tlast = '1') = (rd mod 3 = 0)
          report "head wrong at " & integer'image(i) severity failure;
      end if;
      -- bias alternates so full and empty are both reached
      uniform(s1, s2, r); if (i / 100) mod 2 = 0 then p := r < 0.8; else p := r < 0.3; end if;
      uniform(s1, s2, r); if (i / 100) mod 2 = 0 then q := r < 0.3; else q := r < 0.8; end if;
      if p then push <= '1'; else push <= '0'; end if;
      if q then pop <= '1'; else pop <= '0'; end if;
      din.timestamp <= std_logic_vector(to_unsigned(wr, 32));
      if wr mod 3 = 0 then din.tlast <= '1'; else din.tlast <= '0'; end if;
      p := p and n < TAG_DEPTH; q := q and n > 0;
      if p then wr := wr + 1; n := n + 1; end if;
      if q then rd := rd + 1; n := n - 1; end if;
      if p and q then nboth := nboth + 1; end if;
      if n = TAG_DEPTH then nfull := nfull + 1; end if;
      if n = 0 then nempty := nempty + 1; end if;
      wait until falling_edge(clk);
    end loop;
    report "PASS pushed=" & integer'image(wr) & " full=" & integer'image(nfull) &
      " empty=" & integer'image(nempty) & " both=" & integer'image(nboth);
    finish;
  end process;
end;
