-----------------------
--| Simon Huijsman	|--
--| 23/11/2026		|--
-----------------------
--#    SEQUENCE     #--
--#   CONTROLLER    #--
-----------------------

-- Library
LIBRARY ieee;
USE ieee.std_logic_1164.ALL;
USE ieee.std_logic_unsigned.ALL;

-- Controls a fixed frame sequence: load once and shift ten times to create serial data output with preamble.
-- The first 7 bits are the preamble, the next 4 bits are the data. (0111110 + data)
-- Every step only happens on a pn_start pulse of the PN generator, so every bit of the frame lasts exactly
-- one full PN period (31 chips). Because ld and sh are high together with pn_start, the data register changes
-- at the same clock edge as the PN generator restarts its sequence (bit synchronisation).
-- @Param rst_b:    input signal of type std_logic; resets the state machine when low
-- @Param pn_start: input signal of type std_logic; high during the last chip of every PN period
-- @Output ld: output signal of type std_logic; activates 'load' signal in the shift register
-- @Output sh: output signal of type std_logic; activates 'shift' signal in the shift register

-- In en uitgangen
ENTITY seq_contr IS
PORT(
    clk:        IN  std_logic;
    EC:         IN  std_logic;
    rst_b:      IN  std_logic;
	pn_start:   IN  std_logic;
	ld:	        OUT std_logic;
    sh:         OUT std_logic
	);
END;

ARCHITECTURE behaviour OF seq_contr IS
-- Create type for the state machine
TYPE state IS (LOAD, SHIFT);
-- Constants en signals declaration
CONSTANT zero:      std_logic_vector(3 DOWNTO 0) := "0000";
CONSTANT last_sh:   std_logic_vector(3 DOWNTO 0) := "1001";    -- 10th shift (counter starts at 0)

SIGNAL pres_state, next_state:  state := LOAD;
SIGNAL p_count, n_count:        std_logic_vector(3 DOWNTO 0) := zero;   -- number of shifts in this frame

BEGIN
-- Two process method: state machine (sequential and combinational)
    -- Process 1: sequential logic
    seq: PROCESS(clk)
    BEGIN
        IF rising_edge(clk) AND EC = '1' THEN
            IF rst_b = '0' THEN
                pres_state <= LOAD;
                p_count <= zero;
            ELSE
                pres_state <= next_state;
                p_count <= n_count;
            END IF;
        END IF;
    END PROCESS seq;

    -- Process 2: combinational logic
    comb: PROCESS(pres_state, p_count, pn_start)
    BEGIN
        -- default values: nothing happens until the next pn_start
        ld <= '0';
        sh <= '0';
        next_state <= pres_state;
        n_count <= p_count;

        CASE pres_state IS
            WHEN LOAD =>                            -- first bit of the frame: load preamble + data
                IF pn_start = '1' THEN
                    ld <= '1';
                    n_count <= zero;
                    next_state <= SHIFT;
                END IF;
            WHEN SHIFT =>                           -- next 10 bits: shift once per PN period
                IF pn_start = '1' THEN
                    sh <= '1';
                    IF p_count = last_sh THEN       -- last bit of the frame is on the output
                        n_count <= zero;
                        next_state <= LOAD;
                    ELSE
                        n_count <= p_count + 1;
                    END IF;
                END IF;
            WHEN OTHERS =>
                next_state <= LOAD;
        END CASE;
    END PROCESS comb;
END;
