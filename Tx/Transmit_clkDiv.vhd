-----------------------
--| Simon Huijsman	|--
--| 13/12/2026		|--
-----------------------
--#  CLOCK DIVIDER  #--
--# FOR TRANSMITTER #--
-----------------------

-- Library
LIBRARY ieee;
USE ieee.std_logic_1164.ALL;
USE ieee.std_logic_unsigned.ALL;

-- The clock divider is used to slow down the transmitter, so the receiver has enough time for synchronisation.
-- It takes the top file of the transmitter (Transmit.vhd) as a component and adds a simple 14-bit clock. The 
-- overflow of the counter activates the enable clock (EC) in the transmitter.
-- * main file: Transmit.vhd

-- In en uitgangen
ENTITY Transmit_clk_div IS
GENERIC (N:     natural := 14);
PORT(
	clk:        IN  std_logic;
    rst_b:      IN  std_logic;
    btn_up:     IN  std_logic;
    btn_down:   IN  std_logic;
    pn_sel:     IN  std_logic_vector(1 DOWNTO 0);
	sdo_spread:	OUT std_logic;
    seg_out:    OUT std_logic_vector(7 DOWNTO 0);
    an_out:     OUT std_logic_vector(7 DOWNTO 0)
	);
END;

ARCHITECTURE behaviour OF Transmit_clk_div IS
-- Import Transmitter top file
COMPONENT Transmitter
	PORT(clk:		IN  std_logic;
        EC:         IN  std_logic;
		rst_b:      IN  std_logic;
		btn_up:     IN  std_logic;
		btn_down:   IN  std_logic;
		pn_sel:     IN  std_logic_vector(1 DOWNTO 0);
		sdo_spread: OUT std_logic;
		seg_out:    OUT std_logic_vector(7 DOWNTO 0);
		an_out:     OUT std_logic_vector(7 DOWNTO 0));
END COMPONENT;

FOR Trans_data: Transmitter USE ENTITY work.Transmitter(behaviour);

-- Constants en signals declaration
CONSTANT zero:              std_logic_vector((N-1) DOWNTO 0) := (OTHERS => '0');

SIGNAL p_count, n_count:    std_logic_vector((N-1) DOWNTO 0) := zero;
SIGNAL div_clk:             std_logic := '0';

BEGIN
Trans_data: Transmitter
    PORT MAP(
        clk         => clk,
        EC          => div_clk,
        rst_b       => rst_b,
        btn_up      => btn_up,
        btn_down    => btn_down,
        pn_sel      => pn_sel,
        sdo_spread  => sdo_spread,
        seg_out     => seg_out,
        an_out      => an_out
    );

-- Two process method (sequential and combinational)
    -- Process 1: sequential logic
    seq: PROCESS(clk)
    BEGIN
        IF rising_edge(clk) THEN
            IF rst_b = '0' THEN p_count <= zero;
            ELSE                p_count <= n_count;
            END IF;
        END IF;
    END PROCESS seq;

    -- Process 2: combinational logic
    comb: PROCESS(p_count)
    BEGIN
        n_count <= p_count + 1;
        IF p_count = zero THEN  div_clk <= '1';
        ELSE                    div_clk <= '0';
        END IF;
    END PROCESS comb;
END;
