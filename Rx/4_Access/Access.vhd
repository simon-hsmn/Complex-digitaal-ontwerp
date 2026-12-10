-----------------------
--| Simon Huijsman	|--
--| 07/12/2026		|--
-----------------------
--# RX ACCESS LAYER	#--
-----------------------

-- Library
LIBRARY ieee;
USE ieee.std_logic_1164.ALL;
USE ieee.std_logic_unsigned.ALL;

-- This file implements the data link layer of the transmitter. It includes the sequence controller and
-- data register components. The data link layer takes input from the application layer and generates
-- serial data output with a preamble. The sequence controller manages the loading and shifting of data
-- @Param rst_b:        input signal of type std_logic; resets the data link layer when low
-- @Param sd_in:        input signal of type std_logic; the serial data input (1-bit data stream)
-- @Param pn_sel:       input signal of type std_logic_vector(1 DOWNTO 0); selects the PN sequence to be used for spreading
-- @Output pn_start:    output signal of type std_logic; starts the PN sequence generator when high
-- @Output sdo_spread:  output signal of type std_logic; the serial data output (1-bit data stream)

-- In en uitgangen
ENTITY Access_rx IS
PORT(
	clk:        IN  std_logic;
    EC:         IN  std_logic;
    rst_b:      IN  std_logic;
    sdi_spread: IN  std_logic;
    pn_sel:     IN  std_logic_vector(1 DOWNTO 0);
    bit_sample: OUT std_logic;
	databit:	OUT std_logic
	);
END;

ARCHITECTURE behaviour OF Access_rx IS
-- Constants en signals declaration
SIGNAL sequenc:      std_logic;
SIGNAL seq_det:      std_logic;
SIGNAL pn_seq:       std_logic;
SIGNAL sdi_despread: std_logic;
SIGNAL despreaded:   std_logic;
SIGNAL chip_sample:  std_logic;
SIGNAL chip_sample1: std_logic;
SIGNAL chip_sample2: std_logic;
SIGNAL extb:         std_logic;
SIGNAL pn_ml1:       std_logic;
SIGNAL pn_ml2:       std_logic;
SIGNAL pn_gold:      std_logic;
SIGNAL bit_samp:     std_logic;

-- Components import
COMPONENT dpll
    PORT(
	    clk:            IN  std_logic;
        EC:             IN  std_logic;
        rst_b:          IN  std_logic;
        sdi_spread:     IN  std_logic;
        extb_out:       OUT std_logic;
        chip_sample:    OUT std_logic;
        chip_sample1:   OUT std_logic;
        chip_sample2:   OUT std_logic
	);
END COMPONENT;

COMPONENT pn_gen_nco
    PORT (
        clk:            IN  std_logic;
        EC:             IN  std_logic;
    	rst_b:          IN  std_logic;
        seq_det:        IN  std_logic;
        chip_sample:    IN  std_logic;
	    full_seq:	    OUT std_logic;
        pn_ml1:         OUT std_logic;
        pn_ml2:         OUT std_logic;
        pn_gold:        OUT std_logic
    );
END COMPONENT;

COMPONENT matched_filter
    PORT(
	    clk:        IN  std_logic;
        EC:         IN  std_logic;
        rst_b:      IN  std_logic;
        sdi_spread: IN  std_logic;
        pn_sel:     IN  std_logic_vector(1 DOWNTO 0);
        seq_det:    OUT std_logic
	);
END COMPONENT;

COMPONENT correlator
    PORT (
        clk:            IN  std_logic;
        EC:             IN  std_logic;
	    rst_b:          IN  std_logic;
        bit_sample:     IN  std_logic;
        chip_sample2:   IN  std_logic;
        sdi_despread:   IN  std_logic;
        databit:        OUT std_logic
    );
END COMPONENT;

FOR dpll_inst: dpll             USE ENTITY work.dpll(behaviour);
FOR pn_generator: pn_gen_nco    USE ENTITY work.pn_gen_nco(behaviour);
FOR match_fltr: matched_filter  USE ENTITY work.matched_filter(behaviour);
FOR correlator_inst: correlator USE ENTITY work.correlator(behaviour);

BEGIN
-- Component port mapping
    dpll_inst: dpll
    PORT MAP(
        clk          => clk,
        EC           => EC,
        rst_b        => rst_b,
        sdi_spread   => sdi_spread,
        extb_out     => extb,
        chip_sample  => chip_sample,
        chip_sample1 => chip_sample1,
        chip_sample2 => chip_sample2
    );

    pn_generator: pn_gen_nco
    PORT MAP (
        clk          => clk,
        EC           => EC,
        rst_b        => rst_b,
        seq_det      => seq_det,
        chip_sample  => chip_sample1,
        full_seq     => bit_samp,
        pn_ml1       => pn_ml1,
        pn_ml2       => pn_ml2,
        pn_gold      => pn_gold
    );

    match_fltr: matched_filter
    PORT MAP(
        clk         => clk,
        EC          => EC,
        rst_b       => rst_b,
        sdi_spread  => sdi_spread,
        pn_sel      => pn_sel,
        seq_det     => sequenc
    );

    correlator_inst: correlator
    PORT MAP(
        clk           => clk,
        EC            => EC,
        rst_b         => rst_b,
        bit_sample    => bit_samp,
        chip_sample2  => chip_sample2,
        sdi_despread  => sdi_despread,
        databit       => databit
    );

    bit_sample <= bit_samp;

    mux_filter: PROCESS(pn_sel, sequenc, extb)
    BEGIN
        CASE pn_sel IS
            WHEN "00" =>
                seq_det <= extb;
            WHEN OTHERS =>
                seq_det <= sequenc;
        END CASE;
    END PROCESS mux_filter;

    mux_pngen: PROCESS(pn_sel, pn_ml1, pn_ml2, pn_gold)
    BEGIN
        CASE pn_sel IS
            WHEN "01" =>
                pn_seq <= pn_ml1;
            WHEN "10" =>
                pn_seq <= pn_ml2;
            WHEN OTHERS =>
                pn_seq <= pn_gold;
        END CASE;
    END PROCESS mux_pngen;

    mux_despread: PROCESS(pn_sel, despreaded, sdi_spread)
    BEGIN
        CASE pn_sel IS
            WHEN "00" =>
                sdi_despread <= sdi_spread;
            WHEN OTHERS =>
                sdi_despread <= despreaded;
        END CASE;
    END PROCESS mux_despread;

    despreading: PROCESS(clk)
    BEGIN
        IF rising_edge(clk) AND EC = '1' THEN
            IF rst_b = '0' THEN
                sdi_despread <= '0';
            ELSIF chip_sample2 = '1' THEN
                despreaded <= sdi_spread XOR pn_seq;
            END IF;
        END IF; 
    END PROCESS despreading;
END;
