-----------------------
--| Simon Huijsman	|--
--| 30/11/2026		|--
-----------------------
--# TRANSMITTER TOP	#--
-----------------------

-- Library
LIBRARY ieee;
USE ieee.std_logic_1164.ALL;
USE ieee.std_logic_unsigned.ALL;

-- This file is the top level of the transmitter (Nexys 4 DDR board). It connects the clock divider with the
-- three layers of the transmitter:
--  * application layer: two buttons change a 4-bit value that is shown on the 7-segment display
--  * data link layer:   puts the 4-bit value behind a 7-bit preamble (0111110) and sends it serially
--  * access layer:      spreads every bit with the selected PN code (DSSS) and sends the chips to the antenna
-- @Param EC:           input signal to slow down the clock, important for correct synchronization
-- @Param rst_b:        input signal of type std_logic; resets the transmitter when low
-- @Param btn_up:       input signal of type std_logic; increments the value when the button is released
-- @Param btn_down:     input signal of type std_logic; decrements the value when the button is released
-- @Param pn_sel:       input signal of type std_logic_vector(1 DOWNTO 0); selects the PN code (00 = no spreading)
-- @Output sdo_spread:  output signal of type std_logic; the spread serial data output to the antenna
-- @Output seg_out:     output signal of type std_logic_vector(7 DOWNTO 0); the 7-segment display output (active low)
-- @Output an_out:      output signal of type std_logic_vector(7 DOWNTO 0); the anodes of the 7-segment display (active low)

-- In en uitgangen
ENTITY Transmitter IS
PORT(
	clk:        IN  std_logic;
    EC:         IN  std_logic;
    rst_b:      IN  std_logic;
    btn_up:     IN  std_logic;
    btn_down:   IN  std_logic;
    pn_sel:     IN  std_logic_vector(1 DOWNTO 0);
	sdo_spread:	OUT std_logic;
    seg_out:    OUT std_logic_vector(7 DOWNTO 0);
    an_out:     OUT std_logic_vector(7 DOWNTO 0)
	);
END;

ARCHITECTURE behaviour OF Transmitter IS
-- Constants en signals declaration
SIGNAL data:       std_logic_vector(3 DOWNTO 0);
SIGNAL sd_out:     std_logic;
SIGNAL pn_start:   std_logic;

-- Components import
COMPONENT App_Layer
    PORT(
        clk:        IN  std_logic;
        EC:         IN  std_logic;
        rst_b:      IN  std_logic;
        btn_up:     IN  std_logic;
        btn_down:   IN  std_logic;
        data:       OUT std_logic_vector(3 DOWNTO 0);
        seg_out:    OUT std_logic_vector(7 DOWNTO 0);
        an_out:     OUT std_logic_vector(7 DOWNTO 0)
    );
END COMPONENT;

COMPONENT Data_Layer
    PORT(
        clk:        IN  std_logic;
        EC:         IN  std_logic;
        rst_b:      IN  std_logic;
        pn_start:   IN  std_logic;
        data:       IN  std_logic_vector(3 DOWNTO 0);
        sd_out:	    OUT std_logic
    );
END COMPONENT;

COMPONENT Access_Layer
    PORT(
        clk:        IN  std_logic;
        EC:         IN  std_logic;
        rst_b:      IN  std_logic;
        sd_in:      IN  std_logic;
        pn_sel:     IN  std_logic_vector(1 DOWNTO 0);
        pn_start:   OUT std_logic;
        sdo_spread:	OUT std_logic
    );
END COMPONENT;

FOR applicationLayer: App_Layer USE ENTITY work.App_Layer(behaviour);
FOR data_linkLayer: Data_Layer USE ENTITY work.Data_Layer(behaviour);
FOR accessLayer: Access_Layer USE ENTITY work.Access_Layer(behaviour);

BEGIN
-- Component port mapping
    applicationLayer: App_Layer
    PORT MAP(
        clk      => clk,
        EC       => EC,
        rst_b    => rst_b,
        btn_up   => btn_up,
        btn_down => btn_down,
        data     => data,
        seg_out  => seg_out,
        an_out   => an_out
    );

    data_linkLayer: Data_Layer
    PORT MAP(
        clk      => clk,
        EC       => EC,
        rst_b    => rst_b,
        pn_start => pn_start,
        data     => data,
        sd_out   => sd_out
    );

    accessLayer: Access_Layer
    PORT MAP(
        clk        => clk,
        EC         => EC,
        rst_b      => rst_b,
        sd_in      => sd_out,
        pn_sel     => pn_sel,
        pn_start   => pn_start,
        sdo_spread => sdo_spread
    );
END;
