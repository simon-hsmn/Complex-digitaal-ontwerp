-----------------------
--| Simon Huijsman	|--
--| 11/12/2026		|--
-----------------------
--#  RECEIVER TOP	#--
-----------------------

-- Library
LIBRARY ieee;
USE ieee.std_logic_1164.ALL;
USE ieee.std_logic_unsigned.ALL;

-- This file is the top level of the receiver (Nexys 4 DDR board). It connects the clock divider with the three
-- layers of the receiver:
--  * access layer:      synchronises with the received chips, despreads them and decides every data bit
--  * data link layer:   collects the received data bits in a shift register
--  * application layer: finds the preamble, keeps the 4-bit data and shows it on the 7-segment display
-- The receiver runs 16 times faster than the transmitter (N_DIV = 10 instead of 14), so every chip is
-- sampled 16 times. The antenna signal comes from another board (other clock), so it first goes through two
-- flip-flops to synchronise it with the clock of this board (no metastability).
-- @Param N_DIV:        generic parameter; bit-length of the clock divider (10 -> 97.7 kHz, 16 x chip rate)
-- @Param rst_b:        input signal of type std_logic; resets the receiver when low
-- @Param sdi_spread:   input signal of type std_logic; the received chips from the antenna
-- @Param pn_sel:       input signal of type std_logic_vector(1 DOWNTO 0); selects the PN code (00 = no spreading)
-- @Output databit:     output signal of type std_logic; the last received data bit (for debugging on a LED)
-- @Output seg_out:     output signal of type std_logic_vector(7 DOWNTO 0); the 7-segment display output (active low)
-- @Output an_out:      output signal of type std_logic_vector(7 DOWNTO 0); the anodes of the 7-segment display (active low)

-- In en uitgangen
ENTITY Receiver IS
PORT(
	clk:        IN  std_logic;
    rst_b:      IN  std_logic;
    sdi_spread: IN  std_logic;
    pn_sel:     IN  std_logic_vector(1 DOWNTO 0);
    databit:    OUT std_logic;
    seg_out:    OUT std_logic_vector(7 DOWNTO 0);
    an_out:     OUT std_logic_vector(7 DOWNTO 0)
	);
END;

ARCHITECTURE behaviour OF Receiver IS
-- Constants en signals declaration
SIGNAL EC:          std_logic := '1';   -- enable clock of the clock divider
SIGNAL sdi_meta:    std_logic := '0';   -- first synchronisation flip-flop
SIGNAL sdi_sync:    std_logic := '0';   -- second synchronisation flip-flop
SIGNAL bit_sample:  std_logic;
SIGNAL databit_i:   std_logic;
SIGNAL data:        std_logic_vector(10 DOWNTO 0);

-- Components import
COMPONENT Access_rx
    PORT(
        clk:        IN  std_logic;
        EC:         IN  std_logic;
        rst_b:      IN  std_logic;
        sdi_spread: IN  std_logic;
        pn_sel:     IN  std_logic_vector(1 DOWNTO 0);
        bit_sample: OUT std_logic;
        databit:    OUT std_logic
    );
END COMPONENT;

COMPONENT Data_rx
    PORT(
        clk:        IN  std_logic;
        EC:         IN  std_logic;
        rst_b:      IN  std_logic;
        bit_sample: IN  std_logic;
        databit:    IN  std_logic;
        data:       OUT std_logic_vector(10 DOWNTO 0)
    );
END COMPONENT;

COMPONENT App_rx
    PORT(
        clk:        IN  std_logic;
        EC:         IN  std_logic;
        rst_b:      IN  std_logic;
        data:       IN  std_logic_vector(10 DOWNTO 0);
        value:      OUT std_logic_vector(3 DOWNTO 0);
        seg_out:    OUT std_logic_vector(7 DOWNTO 0);
        an_out:     OUT std_logic_vector(7 DOWNTO 0)
    );
END COMPONENT;

FOR accessLayer: Access_rx USE ENTITY work.Access_rx(behaviour);
FOR data_linkLayer: Data_rx USE ENTITY work.Data_rx(behaviour);
FOR applicationLayer: App_rx USE ENTITY work.App_rx(behaviour);

BEGIN
-- Component port mapping
    accessLayer: Access_rx
    PORT MAP(
        clk        => clk,
        EC         => EC,
        rst_b      => rst_b,
        sdi_spread => sdi_sync,
        pn_sel     => pn_sel,
        bit_sample => bit_sample,
        databit    => databit_i
    );

    data_linkLayer: Data_rx
    PORT MAP(
        clk        => clk,
        EC         => EC,
        rst_b      => rst_b,
        bit_sample => bit_sample,
        databit    => databit_i,
        data       => data
    );

    applicationLayer: App_rx
    PORT MAP(
        clk        => clk,
        EC         => EC,
        rst_b      => rst_b,
        data       => data,
        value      => OPEN,
        seg_out    => seg_out,
        an_out     => an_out
    );

    -- Synchronisation of the antenna signal (two flip-flops on the system clock)
    sync: PROCESS(clk)
    BEGIN
        IF rising_edge(clk) THEN
            sdi_meta <= sdi_spread;
            sdi_sync <= sdi_meta;
        END IF;
    END PROCESS sync;

    databit <= databit_i;
    EC <= '1';  -- always enable the clock divider (no clock division in the receiver)
END;
