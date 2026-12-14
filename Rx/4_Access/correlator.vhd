-----------------------
--| Simon Huijsman	|--
--| 07/12/2026		|--
-----------------------
--#   CORRELATOR    #--
-----------------------

-- Library
LIBRARY ieee;
USE ieee.std_logic_1164.ALL;
USE ieee.std_logic_unsigned.ALL;

-- The correlator decides which data bit was sent (integrate & dump). A 6-bit up/down counter starts at the
-- threshold value 32 and counts up for every despread chip that is '1' and down for every chip that is '0'.
-- After the last chip of a bit (bit_sample high together with chip_sample2) the MSB of the counter is the
-- data bit (more than half of the 31 chips were '1' -> count >= 32 -> MSB = '1') and the counter restarts at 32.
-- With 31 chips the counter stays between 1 and 63. Without PN code (pn_sel = "00") a bit can be a few chips
-- longer when the receiver synchronises again on a data transition, so the counter stops at 0 and 63
-- (saturation) instead of overflowing.
-- @Param rst_b:          input signal of type std_logic; resets the counter and the data bit when low
-- @Param bit_sample:     input signal of type std_logic; high during the last chip of a bit (full_seq)
-- @Param chip_sample2:   input signal of type std_logic; one count per received chip
-- @Param sdi_despread:   input signal of type std_logic; the despread chip (received chip XOR PN code)
-- @Output databit:       output signal of type std_logic; the received data bit (valid until the next bit)

-- In en uitgangen
ENTITY correlator IS
PORT (
    clk:            IN  std_logic;
    EC:             IN  std_logic;
	rst_b:          IN  std_logic;
    bit_sample:     IN  std_logic;
    chip_sample2:   IN  std_logic;
    sdi_despread:   IN  std_logic;
    databit:        OUT std_logic
    );
END;

ARCHITECTURE behaviour OF correlator IS
-- Constants en signals declaration
CONSTANT init:      std_logic_vector (5 DOWNTO 0) := "100000";   -- start at threshold value of 32
CONSTANT ones:      std_logic_vector (5 DOWNTO 0) := "111111";   -- maximum value 63
CONSTANT zero:      std_logic_vector (5 DOWNTO 0) := "000000";   -- minimum value 0

SIGNAL p_count:     std_logic_vector (5 DOWNTO 0) := init;      -- signals to implement the up/down counter
SIGNAL n_count:     std_logic_vector (5 DOWNTO 0) := init;
SIGNAL p_databit:   std_logic := '0';                           -- D-flip-flop for the data bit

BEGIN
-- Two process method (sequential and combinational)
    -- Process 1: sequential logic
    seq: PROCESS(clk)
    BEGIN
    IF rising_edge(clk) AND EC = '1' THEN
        IF (rst_b = '0') THEN
            p_count <= init;
            p_databit <= '0';
        ELSIF chip_sample2 = '1' THEN
            IF bit_sample = '1' THEN        -- last chip of the bit: dump
                p_databit <= n_count(5);    -- MSB of the counter (including this last chip) is the data bit
                p_count <= init;            -- restart at the threshold for the next bit
            ELSE                            -- integrate
                p_count <= n_count;
            END IF;
        END IF;
    END IF;
    END PROCESS seq;

    -- Process 2: combinational logic
    comb: PROCESS(p_count, sdi_despread)
    BEGIN
    IF sdi_despread = '1' AND p_count /= ones THEN
        n_count <= p_count + 1;
    ELSIF sdi_despread = '0' AND p_count /= zero THEN
        n_count <= p_count - 1;
    ELSE                                -- saturation at 0 and 63
        n_count <= p_count;
    END IF;
    END PROCESS comb;

    databit <= p_databit;
END;
