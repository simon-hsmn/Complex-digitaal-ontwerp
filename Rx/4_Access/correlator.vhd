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

-- This is a template for a VHDL entity. It contains the basic structure of a VHDL entity and architecture,
-- including the library declarations, entity declaration, and architecture declaration.
-- @Param sig_in: input signal of type std_logic
-- @Output sig_out: output signal of type std_logic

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
CONSTANT init:     std_logic_vector (5 DOWNTO 0) := "100000";   -- start at threshold value of 32

SIGNAL p_count:    std_logic_vector (5 DOWNTO 0) := "100000";   -- signals to implement state machine for counting
SIGNAL n_count:    std_logic_vector (5 DOWNTO 0) := "100000";

BEGIN
-- ===================================================
-- COUNTER IMPLEMENTATION (CORRELATOR SPECIFIC)
-- ===================================================
-- Two process method (sequential and combinational)
    -- Process 1: sequential logic
    seq: PROCESS(clk)
    BEGIN
    IF rising_edge(clk) AND EC = '1' THEN
        IF (rst_b = '0') THEN p_count <= init;
        ELSE                  p_count <= n_count;
        END IF;
    END IF;
    END PROCESS seq;
    
    -- Process 2: combinational logic
    comb: PROCESS(p_count, chip_sample2, bit_sample, sdi_despread)
    BEGIN
    IF chip_sample2 = '1' THEN
        IF sdi_despread = '1' THEN
            n_count <= p_count + 1;
        ELSE
            n_count <= p_count - 1;
        END IF;
    ELSE    n_count <= p_count;
    END IF;
    IF bit_sample = '1' THEN
        databit <= p_count(5);  -- Output the MSB of the counter as the databit
        p_count <= init;        -- Reset the counter to the initial value after outputting the databit
        n_count <= init;        -- Ensure the next count starts from the initial value
    END IF;
    END PROCESS comb;
END;