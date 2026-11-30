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

-- Controls a fixed sequence: load once and shift ten times to create serial data output with preamble.
-- The first 7 bits are the preamble, the next 4 bits are the data. (0111110 + data)
-- @Param rst_b:    input signal of type std_logic; resets the state machine when low
-- @Param pn_start: input signal of type std_logic; starts the sequence when high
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
TYPE state IS (IDLE, LOAD, SHIFT);
-- Constants en signals declaration
SIGNAL current_state:   state   := IDLE;
SIGNAL shift_count:     integer := 0;

BEGIN
-- Two process method: state machine (sequential and combinational)
    seq: PROCESS(clk)
    BEGIN
        IF rising_edge(clk) AND EC = '1' THEN
            IF rst_b = '0' THEN
                current_state <= IDLE;
            ELSE
                CASE current_state IS
                    WHEN IDLE =>
                        IF pn_start = '1' THEN
                            current_state <= LOAD;
                        END IF;
                    WHEN LOAD =>    current_state <= SHIFT;
                    WHEN SHIFT =>
                        IF shift_count >= 10 THEN
                            current_state <= IDLE;
                            shift_count <= 0;
                        ELSIF shift_count < 10 THEN
                            shift_count <= shift_count + 1;
                        END IF;
                END CASE;
            END IF;
        END IF;
    END PROCESS;

    comb: PROCESS(current_state)
    BEGIN
        ld <= '1' WHEN current_state = LOAD ELSE '0';
        sh <= '1' WHEN current_state = SHIFT ELSE '0';
    END PROCESS;
END;
