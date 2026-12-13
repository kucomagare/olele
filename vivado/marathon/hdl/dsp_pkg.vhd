library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

package dsp_pkg is
  
  constant DATA_W      : integer := 32;
  constant SAMPLE_W    : integer := 24;
  constant TIMESTAMP_W : integer := 32;
  constant TAG_DEPTH   : integer := 8; -- 

  -- sample link, driven by the sender
  type t_sample_m2s is record
    data     : signed(SAMPLE_W-1 downto 0);
    valid    : std_logic;
  end record;

  type t_sample_s2m is record
    ready : std_logic;
  end record;

  type t_tag is record
    timestamp : std_logic_vector(TIMESTAMP_W-1 downto 0);
    tlast     : std_logic;
  end record;

  function bswap32    (w    : std_logic_vector(DATA_W-1 downto 0))
    return std_logic_vector;
  
  function to_centred (w    : std_logic_vector(DATA_W-1 downto 0);
                       bits : integer range 8 to SAMPLE_W)
    return signed;

  function from_centred (x    : signed(SAMPLE_W-1 downto 0);
                         bits : integer range 8 to SAMPLE_W)
    return std_logic_vector;

  function sample_bits (reg : std_logic_vector(DATA_W-1 downto 0))
    return integer;
end package dsp_pkg;

package body dsp_pkg is

  function bswap32  (w : std_logic_vector(DATA_W-1 downto 0))
    return std_logic_vector is
  begin
    return w(7 downto 0) & w(15 downto 8) & w(23 downto 16) & w(31 downto 24);
  end function;

  
  function to_centred (w    : std_logic_vector(DATA_W-1 downto 0);
                       bits : integer range 8 to SAMPLE_W)
    return signed is
    variable mask : unsigned(SAMPLE_W-1 downto 0);
    variable half : unsigned(SAMPLE_W-1 downto 0);
  begin
    for i in 0 to SAMPLE_W-1 loop
      if i < bits then
        mask(i) := '1';
      else
        mask(i) := '0';
      end if;

      if i = bits-1 then
        half(i) := '1';
      else
        half(i) := '0';
      end if;
    end loop;
   
    return signed((unsigned(w(SAMPLE_W-1 downto 0)) and mask) - half);
  end function;


  function from_centred (x    : signed(SAMPLE_W-1 downto 0);
                         bits : integer range 8 to SAMPLE_W)
    return std_logic_vector is
    variable half : signed(SAMPLE_W+1 downto 0);
    variable maxv : signed(SAMPLE_W+1 downto 0);
    variable sum  : signed(SAMPLE_W+1 downto 0);
  begin
    half := shift_left(to_signed(1, SAMPLE_W+2), bits-1);   -- 2^(bits-1)
    maxv := shift_left(to_signed(1, SAMPLE_W+2), bits) - 1; -- 2^bits -1
    sum  := resize(x, SAMPLE_W+2) + half;

    if sum < 0 then
      sum := to_signed(0, SAMPLE_W+2);
    elsif sum > maxv then
      sum := maxv;
    end if;

    return std_logic_vector(resize(unsigned(sum), DATA_W));
  end function;


  function sample_bits (reg : std_logic_vector(DATA_W-1 downto 0))
    return integer is
    variable v     : unsigned(DATA_W-1 downto 0);
  begin
    v := unsigned(reg);
    
    if v = 0 or v > SAMPLE_W then
      return SAMPLE_W;
    elsif v < 8 then
      return 8;
    else
      return to_integer(v);
    end if;
  end function;
  
end package body dsp_pkg;
