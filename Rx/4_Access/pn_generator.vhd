-----------------------
--| Simon Huijsman	|--
--| 06/12/2026		|--
-----------------------
--#  PN GENERATOR   #--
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
ENTITY pn_gen_nco IS
PORT (
    clk:            IN  std_logic;
    EC:             IN  std_logic;
	rst_b:          IN  std_logic;
    seq_det:        IN  std_logic;
    chip_sample:    IN  std_logic;
	full_seq:	    OUT std_logic;
    pn_ml1:         OUT std_logic;
    pn_ml2:         OUT std_logic;
    pn_gold:        OUT std_logic
    );
END;

ARCHITECTURE behaviour OF pn_gen_nco IS
SIGNAL en:          std_logic := '0';
SIGNAL done:        std_logic := '0';

    COMPONENT pn_gen
    PORT(
        clk:        IN  std_logic;
        EC:         IN  std_logic;
        rst_b:      IN  std_logic;
        pn_start:	OUT std_logic;
        pn_ml1:     OUT std_logic;
        pn_ml2:     OUT std_logic;
        pn_gold:    OUT std_logic
    );
    END COMPONENT;

    FOR pn_generator: pn_gen USE ENTITY work.pn_gen(behaviour);

BEGIN
    pn_generator: pn_gen
    PORT MAP (
        clk         => clk,
        EC          => en,
        rst_b       => rst_b,
        pn_start    => done,
        pn_ml1      => pn_ml1,
        pn_ml2      => pn_ml2,
        pn_gold     => pn_gold
    );

    PROCESS(done, seq_det)
    BEGIN
    IF done = '1' THEN
        en <= '0';
    END IF;

    IF seq_det = '1' AND en = '0' THEN
        en <= '1';
    END IF;
    END PROCESS;

    full_seq <= done;

END;