-----------------------
--| Simon Huijsman	|--
--| 11/12/2026		|--
-----------------------
--# RX APPLICATION	#--
--#      LAYER    	#--
-----------------------

-- Library
LIBRARY ieee;
USE ieee.std_logic_1164.ALL;
USE ieee.std_logic_unsigned.ALL;

-- This file implements the application layer of the receiver. It includes the data latch and the segment
-- decoder. The data latch takes the 4 data bits of a complete frame (after the preamble) of the data link
-- layer and keeps them, the segment decoder shows this value on the 7-segment display.
-- @Param rst_b:    input signal of type std_logic; resets the application layer when low
-- @Param data:     input signal of type std_logic_vector(10 DOWNTO 0); the last 11 received bits
-- @Output value:   output signal of type std_logic_vector(3 DOWNTO 0); the received value
-- @Output seg_out: output signal of type std_logic_vector(7 DOWNTO 0); the 7-segment display output (active low)
-- @Output an_out:  output signal of type std_logic_vector(7 DOWNTO 0); the anodes of the 7-segment display (active low)

-- In en uitgangen
ENTITY App_rx IS
PORT(
	clk:        IN  std_logic;
    EC:         IN  std_logic;
    rst_b:      IN  std_logic;
    data:       IN  std_logic_vector(10 DOWNTO 0);
    value:      OUT std_logic_vector(3 DOWNTO 0);
    seg_out:    OUT std_logic_vector(7 DOWNTO 0);
    an_out:     OUT std_logic_vector(7 DOWNTO 0)
	);
END;

ARCHITECTURE behaviour OF App_rx IS
-- Constants en signals declaration
SIGNAL data_latched:    std_logic_vector(3 DOWNTO 0);

-- Components import
COMPONENT data_latch
    PORT(
        clk:        IN  std_logic;
        EC:         IN  std_logic;
        rst_b:      IN  std_logic;
        data_in:    IN  std_logic_vector(10 DOWNTO 0);
        data_out:   OUT std_logic_vector(3 DOWNTO 0)
    );
END COMPONENT;

COMPONENT seg_deco
	PORT(
		dec_in:         IN  std_logic_vector(3 DOWNTO 0);
		disp:           OUT std_logic_vector(7 DOWNTO 0);
		an:             OUT std_logic_vector(7 DOWNTO 0)
	);
END COMPONENT;

-- Link components to their architecture
FOR latch: data_latch           USE ENTITY work.data_latch(behaviour);
FOR segment_decoder: seg_deco   USE ENTITY work.seg_deco(behaviour);

BEGIN
-- Component port mapping
latch : data_latch
    PORT MAP(
        clk         => clk,
        EC          => EC,
        rst_b       => rst_b,
        data_in     => data,
        data_out    => data_latched);

segment_decoder : seg_deco
    PORT MAP(
        dec_in      => data_latched,
        disp        => seg_out,
        an          => an_out);

value <= data_latched;
END;
