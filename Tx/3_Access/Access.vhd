-----------------------
--| Simon Huijsman	|--
--| 30/11/2026		|--
-----------------------
--#  ACCESS LAYER	#--
-----------------------

-- Library
LIBRARY ieee;
USE ieee.std_logic_1164.ALL;
USE ieee.std_logic_unsigned.ALL;

-- This file implements the access layer of the transmitter. It includes the PN generator and the spreading
-- of the serial data (DSSS). Every data bit is XOR'ed with the selected PN code (one chip per clock enable),
-- so one data bit is spread over one full PN period of 31 chips. The pn_start signal of the PN generator tells
-- the data link layer when the next bit has to be sent.
-- PN code selection (pn_sel): "00" = no spreading (data mode), "01" = ml1, "10" = ml2, "11" = gold code
-- @Param rst_b:        input signal of type std_logic; resets the access layer when low
-- @Param sd_in:        input signal of type std_logic; the serial data input (1-bit data stream)
-- @Param pn_sel:       input signal of type std_logic_vector(1 DOWNTO 0); selects the PN code used for spreading
-- @Output pn_start:    output signal of type std_logic; high during the last chip of every PN period
-- @Output sdo_spread:  output signal of type std_logic; the spread serial data output (chips) to the antenna

-- In en uitgangen
ENTITY Access_Layer IS
PORT(
	clk:        IN  std_logic;
    EC:         IN  std_logic;
    rst_b:      IN  std_logic;
    sd_in:      IN  std_logic;
    pn_sel:     IN  std_logic_vector(1 DOWNTO 0);
    pn_start:   OUT std_logic;
	sdo_spread:	OUT std_logic
	);
END;

ARCHITECTURE behaviour OF Access_Layer IS
-- Constants en signals declaration
SIGNAL pn_ml1:      std_logic;
SIGNAL pn_ml2:      std_logic;
SIGNAL pn_gold:     std_logic;
SIGNAL sdo_none:    std_logic;
SIGNAL sdo_ml1:     std_logic;
SIGNAL sdo_ml2:     std_logic;
SIGNAL sdo_gold:    std_logic;

-- Components import
COMPONENT pn_gen
    PORT(
        clk:        IN  std_logic;
        EC:         IN  std_logic;
        rst_b:      IN  std_logic;
        pn_start:   OUT std_logic;
        pn_ml1:     OUT std_logic;
        pn_ml2:     OUT std_logic;
        pn_gold:    OUT std_logic
    );
END COMPONENT;

FOR pn_generator: pn_gen USE ENTITY work.pn_gen(behaviour);

BEGIN
-- Component port mapping
    pn_generator: pn_gen
    PORT MAP(
        clk      => clk,
        EC       => EC,
        rst_b    => rst_b,
        pn_start => pn_start,
        pn_ml1   => pn_ml1,
        pn_ml2   => pn_ml2,
        pn_gold  => pn_gold
    );

    -- Spreading: XOR the data with every PN code (registered, so the output never glitches)
    seq: PROCESS(clk)
    BEGIN
        IF rising_edge(clk) AND EC = '1' THEN
            IF rst_b = '0' THEN
                sdo_none <= '0';
                sdo_ml1  <= '0';
                sdo_ml2  <= '0';
                sdo_gold <= '0';
            ELSE
                sdo_none <= sd_in;
                sdo_ml1  <= sd_in XOR pn_ml1;
                sdo_ml2  <= sd_in XOR pn_ml2;
                sdo_gold <= sd_in XOR pn_gold;
            END IF;
        END IF;
    END PROCESS seq;

    -- Select the PN code with the dip switches
    mux: PROCESS(pn_sel, sdo_none, sdo_ml1, sdo_ml2, sdo_gold)
    BEGIN
        CASE pn_sel IS
            WHEN "00" =>
                sdo_spread <= sdo_none;
            WHEN "01" =>
                sdo_spread <= sdo_ml1;
            WHEN "10" =>
                sdo_spread <= sdo_ml2;
            WHEN "11" =>
                sdo_spread <= sdo_gold;
            WHEN OTHERS =>
                sdo_spread <= '0';
        END CASE;
    END PROCESS mux;
END;
