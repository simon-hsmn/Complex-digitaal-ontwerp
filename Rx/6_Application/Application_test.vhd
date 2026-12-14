---------------------------
--| Simon Huijsman	    |--
--| 14/12/2026		    |--
---------------------------
--#    RX APPLICATION   #--
--#        LAYER        #--
-->	     TESTBENCH	    <--
---------------------------

-- SIMULATION_TIME: 6300ns (5 + 14 * 4 + 2 = 63 clock cycles)

-- Library
LIBRARY ieee;
USE ieee.std_logic_1164.ALL;
USE ieee.std_logic_unsigned.ALL;

-- Every testvector is an input of 11 bits (like the data link layer gives) and lasts 4 clock cycles.
-- The display only changes when two frames after each other (preamble 0111110 + same data) are received.
-- Look at value and seg_out: 0 -> A -> 7 -> 3 (an_out stays 11111110: only digit 0 is on)

ENTITY App_rx_test IS
END App_rx_test;

ARCHITECTURE structural OF App_rx_test IS 

-- Unit Under Test: uut
    COMPONENT App_rx
	    PORT(clk:		    IN  std_logic;
             EC:            IN  std_logic;
		     rst_b:         IN  std_logic;
		     data:          IN  std_logic_vector(10 DOWNTO 0);
		     value:         OUT std_logic_vector(3 DOWNTO 0);
		     seg_out:       OUT std_logic_vector(7 DOWNTO 0);
		     an_out:        OUT std_logic_vector(7 DOWNTO 0));
    END COMPONENT;

  FOR uut: App_rx USE ENTITY work.App_rx(behaviour);
 
    CONSTANT period:	    time := 100 ns;
	CONSTANT delay:		    time :=  10 ns;
	SIGNAL   end_of_sim:	boolean := false;

-- Interconnection (signals - ports)
    SIGNAL clk:		        std_logic;
	SIGNAL EC:              std_logic := '1';
	SIGNAL rst_b:           std_logic := '0';
	SIGNAL data:            std_logic_vector(10 DOWNTO 0) := (OTHERS => '0');
	SIGNAL value:           std_logic_vector(3 DOWNTO 0);
	SIGNAL seg_out:         std_logic_vector(7 DOWNTO 0);
	SIGNAL an_out:          std_logic_vector(7 DOWNTO 0);
 
BEGIN
    uut : App_rx
	PORT MAP(
        clk 	        => clk,
		EC		        => EC,
		rst_b	        => rst_b,
		data            => data,
		value           => value,
		seg_out	        => seg_out,
		an_out	        => an_out);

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
    PROCEDURE testvector(CONSTANT stimvect : IN std_logic_vector(10 DOWNTO 0))IS
    BEGIN
        data <= stimvect;
	    WAIT FOR period*4;
    END testvector;
    BEGIN
	-- testvector assignment:
	-- Bit 10..4: preamble
	-- Bit  3..0: data

	-- Small offset to simulate true asynchronous behaviour (10% offset with clock)
	WAIT FOR delay;
    -- reset for 5 clock cycles
    rst_b <= '0';
    WAIT FOR period*5;
    rst_b <= '1';

    -- frame with 'A' (first time: not shown yet)
    testvector("01111101010");
    -- expected: output still 0 (first frame)
    testvector("11111010101");      -- shifted: no frame
    testvector("01111101010");      -- frame with 'A' again
    -- expected: output shows A (two frames with the same data)
    testvector("11111010101");
    -- frame with '7', then a frame with a wrong preamble, then '7' again
    testvector("01111100111");
    -- expected: output still A (first frame with 7)
    testvector("11111001110");
    testvector("01111000111");      -- error in the preamble: no frame
    testvector("11110001110");
    testvector("01111100111");
    -- expected: output shows 7
    testvector("11111001110");
    -- inverted frame with '3' (antenna inverts the signal), twice
    testvector("10000011100");
    testvector("00000111001");
    testvector("10000011100");
    -- expected: output shows 3
    testvector("00000111001");
    WAIT FOR period*2;

-- end testvector section
    end_of_sim <= true;
    WAIT;
    END PROCESS tb_gen;
END structural;
