---------------------------
--| Simon Huijsman	    |--
--| 14/12/2026		    |--
---------------------------
--#   RX ACCESS LAYER   #--
-->	     TESTBENCH	    <--
---------------------------

-- SIMULATION_TIME: 1095600ns (5 + 7 + 2 * 5456 + 32 = 10956 clock cycles)

-- Library
LIBRARY ieee;
USE ieee.std_logic_1164.ALL;
USE ieee.std_logic_unsigned.ALL;

-- The testbench sends 2 frames (0111110 1010) like the transmitter: every bit is spread with the gold code
-- (31 chips) and every chip lasts 16 clock cycles (the receiver has no clock divider, EC is always '1').
-- One bit = 31 * 16 = 496 clock cycles, one frame = 11 bits = 5456 clock cycles.
-- What to look at:
--  * bit_sample: a pulse at the end of every bit (every 496 clock cycles) after the synchronisation
--  * databit:    follows the sent bits 0 1 1 1 1 1 0 1 0 1 0, one bit later
-- Change pn_sel and the code constant (code := ml1_code) to test another PN code.

ENTITY Access_rx_test IS
END Access_rx_test;

ARCHITECTURE structural OF Access_rx_test IS 

-- Unit Under Test: uut
    COMPONENT Access_rx
	    PORT(clk:		    IN  std_logic;
             EC:            IN  std_logic;
		     rst_b:         IN  std_logic;
		     sdi_spread:    IN  std_logic;
		     pn_sel:        IN  std_logic_vector(1 DOWNTO 0);
		     bit_sample:    OUT std_logic;
		     databit:       OUT std_logic);
    END COMPONENT;

  FOR uut: Access_rx USE ENTITY work.Access_rx(behaviour);
 
    CONSTANT period:	    time := 100 ns;
	CONSTANT delay:		    time :=  10 ns;
    CONSTANT frame:         std_logic_vector(10 DOWNTO 0) := "01111101010";   -- preamble + data (1010)
    -- chips of one bit for every PN code (first chip on the left)
    CONSTANT ml1_code:      std_logic_vector(30 DOWNTO 0) := "1000010101110110001111100110100";
    CONSTANT gold_code:     std_logic_vector(30 DOWNTO 0) := "0100011000100100000100011101101";
    CONSTANT code:          std_logic_vector(30 DOWNTO 0) := gold_code;
	SIGNAL   end_of_sim:	boolean := false;

-- Interconnection (signals - ports)
    SIGNAL clk:		        std_logic;
	SIGNAL EC:              std_logic := '1';
	SIGNAL rst_b:           std_logic := '0';
	SIGNAL sdi_spread:      std_logic := '0';
	SIGNAL pn_sel:          std_logic_vector(1 DOWNTO 0) := "11";    -- gold code
	SIGNAL bit_sample:      std_logic;
	SIGNAL databit:         std_logic;
 
BEGIN
    uut : Access_rx
	PORT MAP(
        clk 	        => clk,
		EC		        => EC,
		rst_b	        => rst_b,
		sdi_spread      => sdi_spread,
		pn_sel	        => pn_sel,
		bit_sample      => bit_sample,
		databit	        => databit);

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

--	Test Bench: TVI-generator
    tb_gen : PROCESS
    -- one bit: 31 chips (bit XOR PN code), every chip lasts 16 clock cycles
    PROCEDURE send_bit(CONSTANT b : IN std_logic)IS
    BEGIN
        FOR c IN 30 DOWNTO 0 LOOP
            sdi_spread <= b XOR code(c);
            WAIT FOR period*16;
        END LOOP;
    END send_bit;
    BEGIN
	-- Small offset to simulate true asynchronous behaviour (10% offset with clock)
	WAIT FOR delay;
    -- reset for 5 clock cycles
    rst_b <= '0';
    WAIT FOR period*5;
    rst_b <= '1';
    WAIT FOR period*7;      -- the transmitter starts at a random moment

    -- 2 frames, MSB first
    FOR f IN 1 TO 2 LOOP
        FOR i IN 10 DOWNTO 0 LOOP
            send_bit(frame(i));
        END LOOP;
    END LOOP;
    WAIT FOR period*32;     -- time to decide the last bit
    -- expected: databit = 0 (last bit of the frame)

-- end testvector section
    end_of_sim <= true;
    WAIT;
    END PROCESS tb_gen;
END structural;
