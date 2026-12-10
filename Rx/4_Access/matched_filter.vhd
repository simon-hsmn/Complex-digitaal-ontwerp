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

-- This is a template for a VHDL entity. It contains the basic structure of a VHDL entity and architecture,
-- including the library declarations, entity declaration, and architecture declaration.
-- @Param sig_in: input signal of type std_logic
-- @Output sig_out: output signal of type std_logic

-- In en uitgangen
ENTITY matched_filter IS
PORT(
	clk:        IN  std_logic;
    EC:         IN  std_logic;
    rst_b:      IN  std_logic;
    sdi_spread: IN  std_logic;
    pn_sel:     IN  std_logic_vector(1 DOWNTO 0);
    seq_det:    OUT std_logic
	);
END;

ARCHITECTURE behaviour OF matched_filter IS
-- Constants en signals declaration
CONSTANT ml1_ptrn:  std_logic_vector(30 DOWNTO 0) := "0100001010111011000111110011010";
CONSTANT ml2_ptrn:  std_logic_vector(30 DOWNTO 0) := "1110010011010100001110101111100";
CONSTANT gold_ptrn: std_logic_vector(30 DOWNTO 0) := "1010011001101111001001011100110";

SIGNAL chips_reg:   std_logic_vector(30 DOWNTO 0) := (OTHERS => '0');
SIGNAL pn_ptrn:     std_logic_vector(30 DOWNTO 0);

BEGIN
    seq: PROCESS(clk)
    BEGIN
        IF rising_edge(clk) AND EC = '1' THEN
            IF rst_b = '0' THEN
                chips_reg <= (OTHERS => '0');
            ELSIF sdi_spread = '1' THEN
                -- Shift left: newest chip enters at LSB (bit 0)
                chips_reg <= chips_reg(29 DOWNTO 0) & sdi_spread;
            END IF;
        END IF;
    END PROCESS seq;

    comb: PROCESS(pn_sel, chips_reg)
    BEGIN
        CASE pn_sel IS
            WHEN "01"   => pn_ptrn <= ml1_ptrn;         -- Pattern 1 (pn_ml1)
            WHEN "10"   => pn_ptrn <= ml2_ptrn;         -- Pattern 2 (pn_ml2)
            WHEN "11"   => pn_ptrn <= gold_ptrn;        -- Pattern 3 (pn_gold)
            WHEN OTHERS => pn_ptrn <= (OTHERS => '0');  -- no pattern
        END CASE;

        IF (chips_reg = pn_ptrn) OR (chips_reg = NOT pn_ptrn) AND pn_sel /= "00" THEN
            seq_det <= '1';
        ELSE
            seq_det <= '0';
        END IF;
    END PROCESS comb;
END;
