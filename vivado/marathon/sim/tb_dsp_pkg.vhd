library ieee; use ieee.std_logic_1164.all; use ieee.numeric_std.all; use std.env.all;
library work; use work.dsp_pkg.all;
entity tb_dsp_pkg is end;
architecture s of tb_dsp_pkg is
begin
  process
    procedure chk(w : std_logic_vector(31 downto 0); b : integer; e : integer) is
      constant r : signed := to_centred(w, b);
    begin
      assert r'length = 24 and to_integer(r) = e report "to_centred bits=" & integer'image(b) &
        " got " & integer'image(to_integer(r)) & " want " & integer'image(e) severity failure;
    end;
  begin
    assert bswap32(x"00123456") = x"56341200" report "bswap32 wrong" severity failure;
    chk(x"00800000", 24, 0);  chk(x"00000000", 24, -8388608); chk(x"00FFFFFF", 24, 8388607);
    chk(x"FF800000", 24, 0);  chk(x"00000FFF", 12, 2047);     chk(x"00000000", 12, -2048);
    chk(x"ABCDE800", 12, 0);  chk(x"000000FF", 8, 127);       chk(x"00000000", 8, -128);
    report "PASS"; finish;
  end process;
end;
