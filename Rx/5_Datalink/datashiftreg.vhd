-----------------------
--| Simon Huijsman	|--
--| 23/11/2026		|--
-----------------------
--#   DATA SHIFT    #--
--#    REGISTER     #--
-----------------------

-- Library
LIBRARY ieee;
USE ieee.std_logic_1164.ALL;
USE ieee.std_logic_unsigned.ALL;

-- The data shift register is an 11-bit serial-in parallel-out register. Every received data bit is shifted in
-- at the LSB when bit_sample is high. The transmitter sends the MSB first, so after a full frame the register
-- contains the 7-bit preamble (0111110) in bits 10..4 followed by the 4-bit data in bits 3..0.
-- @Param rst_b:      input signal of type std_logic; resets the register when low
-- @Param bit_sample: input signal of type std_logic; shifts the new data bit in when high
-- @Param databit:    input signal of type std_logic; the received data bit of the access layer
-- @Output data:      output signal of type std_logic_vector(10 DOWNTO 0); the last 11 received bits

-- In en uitgangen
ENTITY datashiftreg IS
PORT(
    clk:        IN  std_logic;
    EC:         IN  std_logic;
    rst_b:      IN  std_logic;
	bit_sample: IN  std_logic;
    databit:    IN  std_logic;
    data:       OUT std_logic_vector(10 DOWNTO 0) -- including the preamble (0111110) and the 4-bit data
	);
END;

ARCHITECTURE behaviour OF datashiftreg IS
-- Constants en signals declaration
SIGNAL regi: std_logic_vector(10 DOWNTO 0) := (others => '0');

BEGIN
-- Two process method (sequential and combinational)
    -- Process 1: sequential logic
    seq: PROCESS(clk)
    BEGIN
        IF rising_edge(clk) AND EC = '1' THEN
            IF rst_b = '0' THEN
                regi <= (others => '0');
            ELSE
                IF bit_sample = '1' THEN
                    regi <= regi(9 DOWNTO 0) & databit; -- Shift left: newest bit enters at LSB (bit 0)
                END IF;
            END IF;
        END IF;
    END PROCESS seq;

    -- Process 2: combinational logic
    comb: PROCESS(regi)
    BEGIN
        data <= regi; -- Output the register contents as the data output
    END PROCESS comb;
END;
