-----------------------
--| Simon Huijsman	|--
--| 06/12/2026		|--
-----------------------
--# MATCHED FILTER  #--
-----------------------

-- Library
LIBRARY ieee;
USE ieee.std_logic_1164.ALL;
USE ieee.std_logic_unsigned.ALL;

-- The matched filter searches the start of a bit in the received chips (acquisition). The last 31 chips are
-- kept in a shift register (one new chip at every chip_sample). When these chips are equal to one full period
-- of the selected PN code (data bit '0') or to the inverted PN code (data bit '1'), the last chip of a bit has
-- just been received and seq_det becomes high. The PN generator of the receiver uses this to synchronise.
-- The patterns are the chips of one bit period of the transmitter, oldest chip (bit 30) first.
-- @Param rst_b:       input signal of type std_logic; resets the shift register when low
-- @Param sdi_spread:  input signal of type std_logic; the received chips
-- @Param chip_sample: input signal of type std_logic; sample pulse in the middle of every chip (from the DPLL)
-- @Param pn_sel:      input signal of type std_logic_vector(1 DOWNTO 0); selects the PN code to search for
-- @Output seq_det:    output signal of type std_logic; high when a full PN period (or its inverse) is found

-- In en uitgangen
ENTITY matched_filter IS
PORT(
	clk:            IN  std_logic;
    EC:             IN  std_logic;
    rst_b:          IN  std_logic;
    sdi_spread:     IN  std_logic;
    chip_sample:    IN  std_logic;
    pn_sel:         IN  std_logic_vector(1 DOWNTO 0);
    seq_det:        OUT std_logic
	);
END;

ARCHITECTURE behaviour OF matched_filter IS
-- Constants en signals declaration
CONSTANT ml1_ptrn:  std_logic_vector(30 DOWNTO 0) := "1000010101110110001111100110100";
CONSTANT ml2_ptrn:  std_logic_vector(30 DOWNTO 0) := "1100001101010010001011111011001";
CONSTANT gold_ptrn: std_logic_vector(30 DOWNTO 0) := "0100011000100100000100011101101";

SIGNAL chips_reg:   std_logic_vector(30 DOWNTO 0) := (OTHERS => '0');
SIGNAL pn_ptrn:     std_logic_vector(30 DOWNTO 0);

BEGIN
-- Two process method (sequential and combinational)
    -- Process 1: sequential logic (chip shift register)
    seq: PROCESS(clk)
    BEGIN
        IF rising_edge(clk) AND EC = '1' THEN
            IF rst_b = '0' THEN
                chips_reg <= (OTHERS => '0');
            ELSIF chip_sample = '1' THEN
                -- Shift left: newest chip enters at LSB (bit 0)
                chips_reg <= chips_reg(29 DOWNTO 0) & sdi_spread;
            END IF;
        END IF;
    END PROCESS seq;

    -- Process 2: combinational logic (pattern compare)
    comb: PROCESS(pn_sel, chips_reg, pn_ptrn)
    BEGIN
        CASE pn_sel IS
            WHEN "01"   => pn_ptrn <= ml1_ptrn;         -- Pattern 1 (pn_ml1)
            WHEN "10"   => pn_ptrn <= ml2_ptrn;         -- Pattern 2 (pn_ml2)
            WHEN "11"   => pn_ptrn <= gold_ptrn;        -- Pattern 3 (pn_gold)
            WHEN OTHERS => pn_ptrn <= (OTHERS => '0');  -- no pattern (no spreading)
        END CASE;

        IF pn_sel /= "00" AND ((chips_reg = pn_ptrn) OR (chips_reg = NOT pn_ptrn)) THEN
            seq_det <= '1';
        ELSE
            seq_det <= '0';
        END IF;
    END PROCESS comb;
END;
