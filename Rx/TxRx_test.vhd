---------------------------
--| Simon Huijsman	    |--
--| 14/12/2026		    |--
---------------------------
--#  TRANSMITTER + RX   #--
-->	     TESTBENCH	    <--
---------------------------

-- SIMULATION_TIME: 35572000ns (128 + 87296 + 2400 + 87296 + 4000 + 87296 + 87296 = 355712 clock cycles)

-- Library
LIBRARY ieee;
USE ieee.std_logic_1164.ALL;
USE ieee.std_logic_unsigned.ALL;

-- The output of the transmitter is connected to the input of the receiver; the "air" between them adds a
-- delay of 777 ns. The testbench makes both clock enables itself, with the same ratio as on the boards
-- (transmitter 2^14, receiver 2^10 -> 16 samples per chip), but 256 times faster:
--   EC_tx: 1 clock cycle high every 64 clock cycles (one chip = 64 clock cycles)
--   EC_rx: 1 clock cycle high every  4 clock cycles (16 samples per chip)
-- One frame = 11 bits * 31 chips * 64 = 21824 clock cycles. The receiver only shows a new value after two
-- frames with the same value, so after every change we wait 4 frames (87296 clock cycles).
-- What to look at (seg_tx = display transmitter, seg_rx = display receiver):
--  1. after the reset:                  both show 0           (11000000)
--  2. button up 3 times:                seg_tx 3 immediately, seg_rx 3 a few frames later (10110000)
--  3. button down 5 times:              seg_tx E immediately, seg_rx E a few frames later (10000110)
--  4. other PN code (ml1) on both:      the receiver synchronises again, seg_rx stays E

ENTITY Tx_Rx_Test IS
END Tx_Rx_test;

ARCHITECTURE structural OF Tx_Rx_test IS 

-- Units Under Test
    COMPONENT Transmitter
	    PORT(clk:		    IN  std_logic;
             EC:            IN  std_logic;
             rst_b:         IN  std_logic;
             btn_up:        IN  std_logic;
             btn_down:      IN  std_logic;
             pn_sel:        IN  std_logic_vector(1 DOWNTO 0);
             sdo_spread:    OUT std_logic;
             seg_out:       OUT std_logic_vector(7 DOWNTO 0);
             an_out:        OUT std_logic_vector(7 DOWNTO 0));
    END COMPONENT;

    COMPONENT Receiver
	    PORT(clk:		    IN  std_logic;
             EC:            IN  std_logic;
             rst_b:         IN  std_logic;
             sdi_spread:    IN  std_logic;
             pn_sel:        IN  std_logic_vector(1 DOWNTO 0);
             seg_out:       OUT std_logic_vector(7 DOWNTO 0);
             an_out:        OUT std_logic_vector(7 DOWNTO 0));
    END COMPONENT;

  FOR tx_board: Transmitter USE ENTITY work.Transmitter(behaviour);
  FOR rx_board: Receiver    USE ENTITY work.Receiver(behaviour);
 
    CONSTANT period:	    time := 100 ns;
	CONSTANT delay:		    time :=  10 ns;

	SIGNAL   end_of_sim:	boolean := false;

-- Clock division for simulation (div_tx = 16 * div_rx)
    CONSTANT div_tx:        natural := 64;                  -- EC_tx every 64 clock cycles (2^14 on the board)
    CONSTANT div_rx:        natural := 4;                   -- EC_rx every  4 clock cycles (2^10 on the board)
    CONSTANT frame_time:    time := 11 * 31 * div_tx * period;   -- one frame of the transmitter
    CONSTANT air_delay:     time := 777 ns;                 -- delay between the two antennas

-- Interconnection (signals - ports)
    SIGNAL clk:		        std_logic;
    SIGNAL EC_tx:           std_logic := '0';
    SIGNAL EC_rx:           std_logic := '0';
	SIGNAL rst_b:           std_logic := '0';
	SIGNAL btn_up:          std_logic := '0';
	SIGNAL btn_down:        std_logic := '0';
	SIGNAL pn_sel:          std_logic_vector(1 DOWNTO 0) := "11";    -- gold code on both boards
	SIGNAL sdo_spread:      std_logic;
	SIGNAL sdi_spread:      std_logic;
	SIGNAL seg_tx, an_tx:   std_logic_vector(7 DOWNTO 0);
	SIGNAL seg_rx, an_rx:   std_logic_vector(7 DOWNTO 0);
 
BEGIN
    tx_board : Transmitter
	PORT MAP(
        clk 	    => clk,
        EC          => EC_tx,
		rst_b	    => rst_b,
		btn_up	    => btn_up,
		btn_down    => btn_down,
		pn_sel	    => pn_sel,
		sdo_spread  => sdo_spread,
		seg_out	    => seg_tx,
		an_out	    => an_tx);

    rx_board : Receiver
	PORT MAP(
        clk 	    => clk,
        EC          => EC_rx,
		rst_b	    => rst_b,
		sdi_spread  => sdi_spread,
		pn_sel	    => pn_sel,
		seg_out	    => seg_rx,
		an_out	    => an_rx);

    -- The air between the two antennas
    sdi_spread <= TRANSPORT sdo_spread AFTER air_delay;

	clock : PROCESS
    BEGIN 
       clk <= '0';
       WAIT FOR period/2;
       LOOP
       clk <= '0';
       WAIT FOR period/2;
       clk <= '1';
       WAIT FOR period/2;
       EXIT WHEN end_of_sim;
       END LOOP;
       WAIT;
    END PROCESS clock;

    -- Clock enable transmitter: high during 1 clock cycle every div_tx clock cycles
    enable_tx : PROCESS
    BEGIN
       EC_tx <= '0';
       WAIT FOR delay;
       LOOP
       EC_tx <= '1';
       WAIT FOR period;
       EC_tx <= '0';
       WAIT FOR period*(div_tx-1);
       EXIT WHEN end_of_sim;
       END LOOP;
       WAIT;
    END PROCESS enable_tx;

    -- Clock enable receiver: high during 1 clock cycle every div_rx clock cycles (other phase)
    enable_rx : PROCESS
    BEGIN
       EC_rx <= '0';
       WAIT FOR delay + period;
       LOOP
       EC_rx <= '1';
       WAIT FOR period;
       EC_rx <= '0';
       WAIT FOR period*(div_rx-1);
       EXIT WHEN end_of_sim;
       END LOOP;
       WAIT;
    END PROCESS enable_rx;

--	Test Bench: TVI-generator
    tb_gen : PROCESS
    PROCEDURE testvector(CONSTANT stimvect : IN std_logic_vector(2 DOWNTO 0))IS
    BEGIN
        rst_b       <= stimvect(0);
	    btn_up      <= stimvect(1);
	    btn_down    <= stimvect(2);
	    WAIT FOR period;
    END testvector;
    BEGIN
	-- testvector assignment:
	-- Bit 0: rst_b
	-- Bit 1: btn_up
	-- Bit 2: btn_down

	-- Small offset to simulate true asynchronous behaviour (10% offset with clock)
	WAIT FOR delay;
    -- reset for 128 clock cycles (at least 2 pulses of EC_tx: the reset only works when EC is high)
    testvector("000");
    WAIT FOR period*127;

    -- 1. wait 4 frames
    testvector("001");
    WAIT FOR 4*frame_time - period;
    -- expected: both displays show 0

    -- 2. button up 3 times (400 clock cycles pressed, 400 released: longer than the debouncer)
    FOR i IN 1 TO 3 LOOP
        testvector("011");
        WAIT FOR period*399;
        testvector("001");
        WAIT FOR period*399;
    END LOOP;
    WAIT FOR 4*frame_time;
    -- expected: both displays show 3

    -- 3. button down 5 times
    FOR i IN 1 TO 5 LOOP
        testvector("101");
        WAIT FOR period*399;
        testvector("001");
        WAIT FOR period*399;
    END LOOP;
    WAIT FOR 4*frame_time;
    -- expected: both displays show E

    -- 4. other PN code (ml1) on both boards
    pn_sel <= "01";
    WAIT FOR 4*frame_time;
    -- expected: the receiver still shows E

-- end testvector section
    end_of_sim <= true;
    WAIT;
    END PROCESS tb_gen;
END structural;