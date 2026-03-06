-- ==========================================================
--  File: tb_cipher.vhdl
--  Description: Self-checking testbench for CIPHER
-- ==========================================================

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.textio.all;

entity TB_CIPHER is
end entity;

architecture SIM of TB_CIPHER is
  component CIPHER
    port (
      RESET : in  std_logic;
      CLOCK : in  std_logic;
      LOAD  : in  std_logic;
      KEY   : in  std_logic_vector(39 downto 0);
      READY : in  std_logic;
      DIN   : in  std_logic_vector(7 downto 0);
      VALID : out std_logic;
      DOUT  : out std_logic_vector(7 downto 0)
    );
  end component;

  signal RESET, CLOCK, LOAD, READY, VALID : std_logic := '0';
  signal KEY  : std_logic_vector(39 downto 0);
  signal DIN, DOUT : std_logic_vector(7 downto 0);
  constant KEYWORD : string(5 downto 1) := "sweet";

  -- Clock period
  constant PERIOD : time := 20 ns;

begin
  -- DUT
  UUT: CIPHER
    port map (
      RESET => RESET,
      CLOCK => CLOCK,
      LOAD  => LOAD,
      KEY   => KEY,
      READY => READY,
      DIN   => DIN,
      VALID => VALID,
      DOUT  => DOUT
    );

  -- Clock generation
  process
  begin
    while true loop
      CLOCK <= '0'; wait for PERIOD/2;
      CLOCK <= '1'; wait for PERIOD/2;
    end loop;
  end process;

  -- Stimulus
  process
    type Character_File is file of character;
    file FIN, FOUT : Character_File;
    variable STATUS : file_open_status;
    variable CIN, COUT : character;
    variable EXPECTED, ACTUAL : std_logic_vector(7 downto 0);
    variable MATCH_FAILS : integer := 0;
  begin
    -- Reset
    RESET <= '1'; wait for 3*PERIOD; RESET <= '0';

    -- Build KEY from KEYWORD
    for i in 0 to 4 loop
      KEY(8*i+7 downto 8*i) <= std_logic_vector(to_unsigned(character'pos(KEYWORD(i+1)),8));
    end loop;

    -- Load key
    LOAD <= '1'; wait for PERIOD; LOAD <= '0';

    -- Open plaintext and golden vector files
    file_open(STATUS, FIN, "plain.txt", read_mode);
    assert STATUS = open_ok report "Could not open plain.txt" severity failure;

    file_open(STATUS, FOUT, KEYWORD & ".txt", read_mode);
    assert STATUS = open_ok report "Could not open output file" severity failure;

    while not endfile(FIN) loop
      read(FIN, CIN);
      DIN <= std_logic_vector(to_unsigned(character'pos(CIN),8));

      READY <= '1'; wait for PERIOD; READY <= '0';
      wait for PERIOD;

      if VALID = '1' then
        read(FOUT, COUT);
        EXPECTED := std_logic_vector(to_unsigned(character'pos(COUT),8));
        ACTUAL := DOUT;
        if ACTUAL /= EXPECTED then
          report "Mismatch at character " &
                 integer'image(character'pos(CIN)) severity warning;
          MATCH_FAILS := MATCH_FAILS + 1;
        end if;
      end if;
    end loop;

    file_close(FIN);
    file_close(FOUT);

    if MATCH_FAILS = 0 then
      report "All characters match - test PASSED" severity note;
    else
      report integer'image(MATCH_FAILS) & " mismatches - test FAILED" severity error;
    end if;

    wait;
  end process;

end architecture;
