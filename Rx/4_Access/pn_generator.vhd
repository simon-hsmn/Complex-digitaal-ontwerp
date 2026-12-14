-----------------------
--| Simon Huijsman	|--
--| 06/12/2026		|--
-----------------------
--#  PN GENERATOR   #--
--#   & BIT NCO     #--
-----------------------

-- Library
LIBRARY ieee;
USE ieee.std_logic_1164.ALL;
USE ieee.std_logic_unsigned.ALL;

-- The PN generator of the receiver makes the same three PN codes as the transmitter (two 5-bit feedback shift
-- registers ml1 and ml2, gold = ml1 XOR ml2), but it only takes one step per received chip (chip_sample).
-- It also works as bit NCO: a chip counter (0..30) counts the chips of a bit and full_seq is high during the
-- last chip of every bit (chip 30, the last chip of the PN period).
-- Synchronisation: when seq_det is high at a chip_sample, the generator is loaded so that it follows the
-- transmitter:
--  * PN code selected (pn_sel /= "00"): the matched filter found the last chip of a bit -> load the last
--    chip (chip 30, state S0)
--  * no spreading (pn_sel = "00"): a data transition was found, so this chip is the first chip of a new bit.
--      - the last bit was already finished (chip counter 30 or < 15) -> load the first chip (chip 0, state S1)
--      - the last bit was not finished yet (receiver too late)       -> load the last chip (chip 30), so that
--        the last bit is still decided (with one chip too much) and no bit gets lost
-- @Param rst_b:        input signal of type std_logic; resets the generator when low
-- @Param seq_det:      input signal of type std_logic; synchronisation pulse (matched filter or data transition)
-- @Param chip_sample:  input signal of type std_logic; one step of the PN generator per received chip
-- @Param pn_sel:       input signal of type std_logic_vector(1 DOWNTO 0); selected PN code (00 = no spreading)
-- @Output full_seq:    output signal of type std_logic; high during the last chip of every bit
-- @Output pn_ml1:      output signal of type std_logic; the first PN code
-- @Output pn_ml2:      output signal of type std_logic; the second PN code
-- @Output pn_gold:     output signal of type std_logic; the gold code (ml1 XOR ml2)

-- In en uitgangen
ENTITY pn_gen_nco IS
PORT (
    clk:            IN  std_logic;
    EC:             IN  std_logic;
	rst_b:          IN  std_logic;
    seq_det:        IN  std_logic;
    chip_sample:    IN  std_logic;
    pn_sel:         IN  std_logic_vector(1 DOWNTO 0);
	full_seq:	    OUT std_logic;
    pn_ml1:         OUT std_logic;
    pn_ml2:         OUT std_logic;
    pn_gold:        OUT std_logic
    );
END;

ARCHITECTURE behaviour OF pn_gen_nco IS
-- Constants en signals declaration
CONSTANT ml1_init:  std_logic_vector(4 DOWNTO 0) := "01000";    -- state S0: last chip of a bit (same as the transmitter)
CONSTANT ml2_init:  std_logic_vector(4 DOWNTO 0) := "11100";
CONSTANT ml1_first: std_logic_vector(4 DOWNTO 0) := "10000";    -- state S1: first chip of a bit
CONSTANT ml2_first: std_logic_vector(4 DOWNTO 0) := "11000";
CONSTANT first:     std_logic_vector(4 DOWNTO 0) := "00000";    -- chip counter: first chip of a bit
CONSTANT half:      std_logic_vector(4 DOWNTO 0) := "01111";    -- chip counter: 15, middle of a bit
CONSTANT last:      std_logic_vector(4 DOWNTO 0) := "11110";    -- chip counter: 30, last chip of a bit

SIGNAL p_ml1, n_ml1:    std_logic_vector(4 DOWNTO 0) := ml1_init;
SIGNAL p_ml2, n_ml2:    std_logic_vector(4 DOWNTO 0) := ml2_init;
SIGNAL p_chip, n_chip:  std_logic_vector(4 DOWNTO 0) := last;

BEGIN
-- Two process method (sequential and combinational)
    -- Process 1: sequential logic
    seq: PROCESS(clk)
    BEGIN
        IF rising_edge(clk) AND EC = '1' THEN
            IF rst_b = '0' THEN
                p_ml1 <= ml1_init;
                p_ml2 <= ml2_init;
                p_chip <= last;
            ELSIF chip_sample = '1' THEN
                p_ml1 <= n_ml1;
                p_ml2 <= n_ml2;
                p_chip <= n_chip;
            END IF;
        END IF;
    END PROCESS seq;

    -- Process 2: combinational logic
    comb: PROCESS(p_ml1, p_ml2, p_chip, seq_det, pn_sel)
    BEGIN
        IF seq_det = '1' AND (pn_sel /= "00" OR (p_chip >= half AND p_chip /= last)) THEN
            -- PN code found, or data transition while the last bit is not finished: last chip of a bit
            n_ml1 <= ml1_init;
            n_ml2 <= ml2_init;
            n_chip <= last;
        ELSIF seq_det = '1' THEN
            -- data transition after the last bit was finished: first chip of a new bit
            n_ml1 <= ml1_first;
            n_ml2 <= ml2_first;
            n_chip <= first;
        ELSE
            -- free running, same feedback as the transmitter
            n_ml1 <= p_ml1(3 DOWNTO 0) & (p_ml1(4) XOR p_ml1(1));
            n_ml2 <= p_ml2(3 DOWNTO 0) & (((p_ml2(4) XOR p_ml2(3)) XOR p_ml2(1)) XOR p_ml2(0));
            IF p_chip = last THEN
                n_chip <= first;
            ELSE
                n_chip <= p_chip + 1;
            END IF;
        END IF;

        IF p_chip = last THEN                       -- last chip of the bit (PN period)
            full_seq <= '1';
        ELSE
            full_seq <= '0';
        END IF;
        pn_ml1 <= p_ml1(4);
        pn_ml2 <= p_ml2(4);
        pn_gold <= p_ml1(4) XOR p_ml2(4);
    END PROCESS comb;
END;
