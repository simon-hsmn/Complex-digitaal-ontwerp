---------------------------
--| Simon Huijsman	    |--
--| 14/12/2026		    |--
---------------------------
--#    MATCHED FILTER   #--
-->	     TESTBENCH	    <--
---------------------------

-- SIMULATION_TIME: 21600ns (5 + 20 + 62 + 62 + 62 + 5 = 216 clock cycles)

-- Library
LIBRARY ieee;
USE ieee.std_logic_1164.ALL;
USE ieee.std_logic_unsigned.ALL;

-- Every chip takes 2 clock cycles: one with chip_sample high (the chip is shifted in) and one without.
--  part 1: 10 random chips                          -> seq_det stays low
--  part 2: one bit '0' = the PN code ml1 (31 chips)  -> seq_det high after the last chip
--  part 3: one bit '1' = the inverted code ml1       -> seq_det high after the last chip
--  part 4: pn_sel changes to gold, the code ml1 again -> seq_det stays low (wrong code)

ENTITY matched_filter_test IS
END matched_filter_test;

ARCHITECTURE structural OF matched_filter_test IS 

-- Unit Under Test: uut
    COMPONENT matched_filter
	    PORT(clk:		    IN  std_logic;
             EC:            IN  std_logic;
		     rst_b:         IN  std_logic;
		     sdi_spread:    IN  std_logic;
		     chip_sample:   IN  std_logic;
		     pn_sel:        IN  std_logic_vector(1 DOWNTO 0);
		     seq_det:       OUT std_logic);
    END COMPONENT;

  FOR uut: matched_filter USE ENTITY work.matched_filter(behaviour);
 
    CONSTANT period:	    time := 100 ns;
	CONSTANT delay:		    time :=  10 ns;
    CONSTANT ml1_code:      std_logic_vector(30 DOWNTO 0) := "1000010101110110001111100110100";    -- first chip on the left
    CONSTANT random:        std_logic_vector(9 DOWNTO 0)  := "1101001110";
	SIGNAL   end_of_sim:	boolean := false;

-- Interconnection (signals - ports)
    SIGNAL clk:		        std_logic;
	SIGNAL EC:              std_logic := '1';
	SIGNAL rst_b:           std_logic := '0';
	SIGNAL sdi_spread:      std_logic := '0';
	SIGNAL chip_sample:     std_logic := '0';
	SIGNAL pn_sel:          std_logic_vector(1 DOWNTO 0) := "01";    -- ml1
	SIGNAL seq_det:         std_logic;
 
BEGIN
    uut : matched_filter
	PORT MAP(
        clk 	        => clk,
		EC		        => EC,
		rst_b	        => rst_b,
		sdi_spread      => sdi_spread,
		chip_sample     => chip_sample,
		pn_sel	        => pn_sel,
		seq_det	        => seq_det);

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
    PROCEDURE testvector(CONSTANT stimvect : IN std_logic_vector(2 DOWNTO 0))IS
    BEGIN
        rst_b       <= stimvect(0);
	    sdi_spread  <= stimvect(1);
	    chip_sample <= stimvect(2);
	    WAIT FOR period;
    END testvector;
    -- one chip: 1 clock cycle with chip_sample high, 1 clock cycle low
    PROCEDURE send_chip(CONSTANT chip : IN std_logic)IS
    BEGIN
        testvector('1' & chip & '1');
        testvector('0' & chip & '1');
    END send_chip;
    BEGIN
	-- testvector assignment:
	-- Bit 0: rst_b
	-- Bit 1: sdi_spread
	-- Bit 2: chip_sample

	-- Small offset to simulate true asynchronous behaviour (10% offset with clock)
	WAIT FOR delay;
    -- reset for 5 clock cycles
    testvector("000");
    WAIT FOR period*4;

    -- part 1: 10 random chips
    FOR i IN 9 DOWNTO 0 LOOP send_chip(random(i)); END LOOP;
    -- part 2: bit '0' = PN code ml1
    FOR i IN 30 DOWNTO 0 LOOP send_chip(ml1_code(i)); END LOOP;
    -- expected: seq_det is high (last chip of the PN code)
    -- part 3: bit '1' = inverted PN code ml1
    FOR i IN 30 DOWNTO 0 LOOP send_chip(NOT ml1_code(i)); END LOOP;
    -- expected: seq_det is high (last chip of the inverted PN code)
    -- part 4: other PN code selected (gold), send ml1 again
    pn_sel <= "11";
    FOR i IN 30 DOWNTO 0 LOOP send_chip(ml1_code(i)); END LOOP;
    -- expected: seq_det stays low (wrong PN code)
    testvector("001");
    WAIT FOR period*4;

-- end testvector section
    end_of_sim <= true;
    WAIT;
    END PROCESS tb_gen;
END structural;
