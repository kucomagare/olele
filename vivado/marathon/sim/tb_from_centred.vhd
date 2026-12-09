library ieee; use ieee.std_logic_1164.all; use ieee.numeric_std.all; use std.env.all;
library work; use work.dsp_pkg.all;
entity tb_from_centred is end;
architecture s of tb_from_centred is
begin
  process
    procedure chk(x : integer; b : integer; e : integer) is
      constant r : std_logic_vector(31 downto 0) := from_centred(to_signed(x, 24), b);
    begin
      assert to_integer(unsigned(r)) = e report "from_centred x=" & integer'image(x) & " bits=" &
        integer'image(b) & " got " & integer'image(to_integer(unsigned(r))) & " want " & integer'image(e) severity failure;
    end;
  begin
    chk(-2048,12,0); chk(0,12,2048); chk(2047,12,4095); chk(5000,12,4095); chk(-3000,12,0);
    chk(-8388608,24,0); chk(0,24,8388608); chk(8388607,24,16777215);
    chk(127,8,255); chk(-128,8,0); chk(200,8,255); chk(-200,8,0);
    -- round trip: every code at 8 and 12 bits, sampled codes at 24, junk upper bits
    for b in 8 to 24 loop
      for c in 0 to 4095 loop
        if c < 2**b then
          assert from_centred(to_centred(std_logic_vector(to_unsigned(c, 32)), b), b) = std_logic_vector(to_unsigned(c, 32))
            report "round trip bits=" & integer'image(b) & " code=" & integer'image(c) severity failure;
        end if;
      end loop;
      assert from_centred(to_centred(std_logic_vector(to_unsigned(2**b-1, 32)), b), b) = std_logic_vector(to_unsigned(2**b-1, 32))
        report "round trip top code bits=" & integer'image(b) severity failure;
    end loop;
    report "PASS"; finish;
  end process;
end;
