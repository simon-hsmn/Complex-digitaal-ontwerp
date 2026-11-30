-----------------------
--| Simon Huijsman	|--
--| 30/11/2026		|--
-----------------------
--# DATA LINK LAYER	#--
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
ENTITY Data_Layer IS
PORT(
	clk:        IN  std_logic;
    EC:         IN  std_logic;
    rst_b:      IN  std_logic;
    pn_start:   IN  std_logic;
    data:       IN  std_logic_vector(3 DOWNTO 0);
	sd_out:	    OUT std_logic
	);
END;

ARCHITECTURE behaviour OF Data_Layer IS
-- Constants en signals declaration
SIGNAL ld:     std_logic;
SIGNAL sh:     std_logic;


-- Components import
COMPONENT seq_contr
    PORT(
        clk:        IN  std_logic;
        EC:         IN  std_logic;
        rst_b:      IN  std_logic;
        pn_start:   IN  std_logic;
        ld:	        OUT std_logic;
        sh:         OUT std_logic
    );
END COMPONENT;

COMPONENT datareg
    PORT(
        clk:    IN  std_logic;
        EC:     IN  std_logic;
        rst_b:  IN  std_logic;
        ld:     IN  std_logic;
        sh:     IN  std_logic;
        data:   IN  std_logic_vector(3 DOWNTO 0);
        sdo:	OUT std_logic
    );
END COMPONENT;

FOR sequence_contr: seq_contr USE ENTITY work.seq_contr(behaviour);
FOR shift_register: datareg USE ENTITY work.datareg(behaviour);

BEGIN
-- Component port mapping
    sequence_contr: seq_contr
    PORT MAP(
        clk      => clk,
        EC       => EC,
        rst_b    => rst_b,
        pn_start => pn_start,
        ld       => ld,
        sh       => sh
    );

    shift_register: datareg
    PORT MAP(
        clk     => clk,
        EC      => EC,
        rst_b   => rst_b,
        ld      => ld,
        sh      => sh,
        data    => data,
        sdo     => sd_out
    );
END;
