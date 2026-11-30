-----------------------
--| Simon Huijsman	|--
--| 23/11/2026		|--
-----------------------
--#  DATA REGISTER  #--
-----------------------

-- Library
LIBRARY ieee;
USE ieee.std_logic_1164.ALL;
USE ieee.std_logic_unsigned.ALL;

-- The data register is an 11-bit register that stores the 4-bit data with a 7-bit preamble. It loads the data
-- at the 'load' signal and shifts all bits as serial data output at the 'shift' signal.
-- The preamble is fixed to 0111110, and the data is provided by the application layer.
-- @Param rst_b: input signal of type std_logic; resets the register when low
-- @Param load: input signal of type std_logic
-- @Param shift: input signal of type std_logic
-- @Output sig_out: output signal of type std_logic

-- In en uitgangen
ENTITY datareg IS
PORT(
    clk:    IN  std_logic;
    EC:     IN  std_logic;
    rst_b:  IN  std_logic;
	ld:     IN  std_logic;
	sh:     IN  std_logic;
    data:   IN  std_logic_vector(3 DOWNTO 0);
	sdo:	OUT std_logic
	);
END;

ARCHITECTURE behaviour OF datareg IS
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
                IF ld = '1' THEN
                    regi <= "0111110" & data; -- Load preamble (0111110) and data (0000)
                ELSIF sh = '1' THEN
                    regi <= regi(9 DOWNTO 0) & '0'; -- Shift the bits to the right
                END IF;
            END IF;
        END IF;
    END PROCESS seq;

    -- Process 2: combinational logic
    comb: PROCESS(regi)
    BEGIN
        sdo <= regi(10); -- Output the MSB of the register as serial data output
    END PROCESS comb;
END;
