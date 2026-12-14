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

-- This file implements the access layer of the receiver. It turns the received chips back into data bits:
--  * DPLL:            chip synchronisation (tracking), makes chip_sample in the middle of every chip
--  * matched filter:  finds the start of a bit by searching the PN code in the chips (acquisition)
--  * PN generator:    makes the same PN code as the transmitter, synchronised with seq_det (bit NCO)
--  * despreading:     received chip XOR PN code gives the data bit again for every chip
--  * correlator:      counts the despread chips of one bit and decides the data bit (integrate & dump)
-- Without spreading (pn_sel = "00") there is no PN code to search for, so the bit synchronisation uses the
-- data transitions (extb) of the DPLL and the chips are not despread.
-- @Param rst_b:        input signal of type std_logic; resets the access layer when low
-- @Param sdi_spread:   input signal of type std_logic; the received chips (synchronised to clk)
-- @Param pn_sel:       input signal of type std_logic_vector(1 DOWNTO 0); selects the PN code (00 = no spreading)
-- @Output bit_sample:  output signal of type std_logic; pulse of one clock enable period when databit is new
-- @Output databit:     output signal of type std_logic; the received data bit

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
SIGNAL extb:         std_logic;
SIGNAL extb_seen:    std_logic := '0';  -- remembers a data transition until the next chip_sample1
SIGNAL chip_sample:  std_logic;
SIGNAL chip_sample1: std_logic;
SIGNAL chip_sample2: std_logic;
SIGNAL seq_mf:       std_logic;         -- seq_det of the matched filter
SIGNAL seq_det:      std_logic;         -- synchronisation pulse for the PN generator
SIGNAL full_seq:     std_logic;
SIGNAL pn_ml1:       std_logic;
SIGNAL pn_ml2:       std_logic;
SIGNAL pn_gold:      std_logic;
SIGNAL pn_seq:       std_logic;
SIGNAL sdi_despread: std_logic;
SIGNAL bit_samp:     std_logic := '0';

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

COMPONENT matched_filter
    PORT(
	    clk:            IN  std_logic;
        EC:             IN  std_logic;
        rst_b:          IN  std_logic;
        sdi_spread:     IN  std_logic;
        chip_sample:    IN  std_logic;
        pn_sel:         IN  std_logic_vector(1 DOWNTO 0);
        seq_det:        OUT std_logic
	);
END COMPONENT;

COMPONENT pn_gen_nco
    PORT (
        clk:            IN  std_logic;
        EC:             IN  std_logic;
    	rst_b:          IN  std_logic;
        seq_det:        IN  std_logic;
        chip_sample:    IN  std_logic;
        pn_sel:         IN  std_logic_vector(1 DOWNTO 0);
	    full_seq:	    OUT std_logic;
        pn_ml1:         OUT std_logic;
        pn_ml2:         OUT std_logic;
        pn_gold:        OUT std_logic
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
FOR match_fltr: matched_filter  USE ENTITY work.matched_filter(behaviour);
FOR pn_generator: pn_gen_nco    USE ENTITY work.pn_gen_nco(behaviour);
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

    match_fltr: matched_filter
    PORT MAP(
        clk          => clk,
        EC           => EC,
        rst_b        => rst_b,
        sdi_spread   => sdi_spread,
        chip_sample  => chip_sample,
        pn_sel       => pn_sel,
        seq_det      => seq_mf
    );

    pn_generator: pn_gen_nco
    PORT MAP (
        clk          => clk,
        EC           => EC,
        rst_b        => rst_b,
        seq_det      => seq_det,
        chip_sample  => chip_sample1,
        pn_sel       => pn_sel,
        full_seq     => full_seq,
        pn_ml1       => pn_ml1,
        pn_ml2       => pn_ml2,
        pn_gold      => pn_gold
    );

    correlator_inst: correlator
    PORT MAP(
        clk           => clk,
        EC            => EC,
        rst_b         => rst_b,
        bit_sample    => full_seq,
        chip_sample2  => chip_sample2,
        sdi_despread  => sdi_despread,
        databit       => databit
    );

    -- Sequential logic: remember a data transition and make the bit_sample pulse
    seq: PROCESS(clk)
    BEGIN
        IF rising_edge(clk) AND EC = '1' THEN
            IF rst_b = '0' THEN
                extb_seen <= '0';
                bit_samp <= '0';
            ELSE
                -- extb can come at any moment, the PN generator only looks at chip_sample1
                IF chip_sample1 = '1' THEN
                    extb_seen <= '0';
                ELSIF extb = '1' THEN
                    extb_seen <= '1';
                END IF;
                -- the correlator has a new data bit after the last chip of the bit
                bit_samp <= full_seq AND chip_sample2;
            END IF;
        END IF;
    END PROCESS seq;

    -- Select the synchronisation source: matched filter or data transition (no spreading)
    mux_filter: PROCESS(pn_sel, seq_mf, extb, extb_seen)
    BEGIN
        CASE pn_sel IS
            WHEN "00" =>
                seq_det <= extb OR extb_seen;
            WHEN OTHERS =>
                seq_det <= seq_mf;
        END CASE;
    END PROCESS mux_filter;

    -- Select the PN code that was used by the transmitter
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

    -- Despreading: XOR the received chip with the PN code (no despreading without PN code)
    despreading: PROCESS(pn_sel, sdi_spread, pn_seq)
    BEGIN
        CASE pn_sel IS
            WHEN "00" =>
                sdi_despread <= sdi_spread;
            WHEN OTHERS =>
                sdi_despread <= sdi_spread XOR pn_seq;
        END CASE;
    END PROCESS despreading;

    bit_sample <= bit_samp;
END;
