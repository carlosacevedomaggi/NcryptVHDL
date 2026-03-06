-- ==========================================================
--  File: cipher.vhdl
--  Description: Simple character-based encryption engine
--  Author: Carlos Acevedo
-- ==========================================================

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity CIPHER is
  port (
    RESET : in  std_logic;                        -- Active-high master reset
    CLOCK : in  std_logic;                        -- Master clock
    LOAD  : in  std_logic;                        -- Key load control
    KEY   : in  std_logic_vector (39 downto 0);   -- 40-bit key (5 ASCII chars)
    READY : in  std_logic;                        -- Plaintext ready
    DIN   : in  std_logic_vector (7 downto 0);    -- Plaintext input
    VALID : out std_logic;                        -- Ciphertext valid
    DOUT  : out std_logic_vector (7 downto 0)     -- Ciphertext output
  );
end CIPHER;

architecture RTL of CIPHER is

  signal LFSR17 : std_logic_vector(17 downto 1);
  signal LFSR23 : std_logic_vector(23 downto 1);
  signal DOUT_INT : std_logic_vector(7 downto 0);
  signal VALID_INT : std_logic := '0';

begin

  process (RESET, CLOCK)
    variable TEMP17 : std_logic_vector(17 downto 1);
    variable TEMP23 : std_logic_vector(23 downto 1);
  begin
    if (RESET = '1') then
      LFSR17 <= (others => '0');
      LFSR23 <= (others => '0');
      DOUT_INT <= (others => '0');
      VALID_INT <= '0';

    elsif rising_edge(CLOCK) then
      if (LOAD = '1') then
        -- Load key into LFSRs
        LFSR17 <= KEY(39 downto 23);
        LFSR23 <= KEY(22 downto 0);
        VALID_INT <= '0';

      elsif (READY = '1') then
        -- Shift both LFSRs eight times
        TEMP17 := LFSR17;
        for i in 1 to 8 loop
          TEMP17 := TEMP17(16 downto 1) & (TEMP17(17) xor TEMP17(14));
        end loop;
        LFSR17 <= TEMP17;

        TEMP23 := LFSR23;
        for i in 1 to 8 loop
          TEMP23 := TEMP23(22 downto 1) &
                     (TEMP23(23) xor TEMP23(18) xor TEMP23(5) xor TEMP23(2));
        end loop;
        LFSR23 <= TEMP23;

        -- One-cycle latency encryption
        DOUT_INT <= DIN xor TEMP23(8 downto 1) xor TEMP17(8 downto 1);
        VALID_INT <= '1';

      else
        VALID_INT <= '0';
      end if;
    end if;
  end process;

  DOUT  <= DOUT_INT;
  VALID <= VALID_INT;

end RTL;
