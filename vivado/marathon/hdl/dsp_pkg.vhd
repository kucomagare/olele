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

  function bswap32    (w    : std_logic_vector(31 downto 0))
    return std_logic_vector;
  
  function to_centred (w    : std_logic_vector(31 downto 0);
                       bits : integer range 8 to 24)
    return signed;
  
end package dsp_pkg;

package body dsp_pkg is

  function bswap32  (w : std_logic_vector(31 downto 0))
    return std_logic_vector is
  begin
    return w(7 downto 0) & w(15 downto 8) & w(23 downto 16) & w(31 downto 24);
  end function;

  function to_centred (w    : std_logic_vector(31 downto 0);
                       bits : integer range 8 to 24)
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
end package body dsp_pkg;
