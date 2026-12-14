-----------------------
--| Simon Huijsman	|--
--| 11/12/2026		|--
-----------------------
--# RX DATA LINK	#--
--#     LAYER       #--
-----------------------

-- Library
LIBRARY ieee;
USE ieee.std_logic_1164.ALL;
USE ieee.std_logic_unsigned.ALL;

-- This file implements the data link layer of the receiver. It contains the data shift register that collects
-- the received data bits of the access layer, so the application layer can find the preamble and the data.
-- @Param rst_b:      input signal of type std_logic; resets the data link layer when low
-- @Param bit_sample: input signal of type std_logic; pulse when a new data bit is received
-- @Param databit:    input signal of type std_logic; the received data bit
-- @Output data:      output signal of type std_logic_vector(10 DOWNTO 0); the last 11 received bits

-- In en uitgangen
ENTITY Data_rx IS
PORT(
	clk:        IN  std_logic;
    EC:         IN  std_logic;
    rst_b:      IN  std_logic;
    bit_sample: IN  std_logic;
    databit:    IN  std_logic;
	data:	    OUT std_logic_vector(10 DOWNTO 0)
	);
END;

ARCHITECTURE behaviour OF Data_rx IS
-- Components import
COMPONENT datashiftreg
    PORT(
        clk:        IN  std_logic;
        EC:         IN  std_logic;
        rst_b:      IN  std_logic;
        bit_sample: IN  std_logic;
        databit:    IN  std_logic;
        data:       OUT std_logic_vector(10 DOWNTO 0)
    );
END COMPONENT;

FOR shift_register: datashiftreg USE ENTITY work.datashiftreg(behaviour);

BEGIN
-- Component port mapping
    shift_register: datashiftreg
    PORT MAP(
        clk        => clk,
        EC         => EC,
        rst_b      => rst_b,
        bit_sample => bit_sample,
        databit    => databit,
        data       => data
    );
END;
