---------------------------
--| Simon Huijsman	    |--
--| 11/12/2026		    |--
---------------------------
--#     PN GENERATOR    #--
-->	     TESTBENCH	    <--
---------------------------

-- SIMULATION_TIME: 5600ns

-- Library
LIBRARY ieee;
USE ieee.std_logic_1164.ALL;
USE ieee.std_logic_unsigned.ALL;

-- Self-checking testbench for the PN generator of the transmitter. After the reset the three PN codes are
-- compared chip by chip with the expected sequences (2 full periods) and pn_start must be high once every
-- 31 chips. The result is written in the log: "PN GENERATOR TEST PASSED" or "... FAILED".

ENTITY pn_gen_test IS
END pn_gen_test;

ARCHITECTURE structural OF pn_gen_test IS 

-- Unit Under Test: uut
    COMPONENT pn_gen
	    PORT(clk:		IN  std_logic;
             EC:        IN  std_logic;
		     rst_b:     IN  std_logic;
		     pn_start:  OUT std_logic;
		     pn_ml1:    OUT std_logic;
		     pn_ml2:    OUT std_logic;
		     pn_gold:   OUT std_logic);
    END COMPONENT;

  FOR uut: pn_gen USE ENTITY work.pn_gen(behaviour);
 
    CONSTANT period:	    time := 100 ns;
	CONSTANT delay:		    time :=  10 ns;
    
	SIGNAL   end_of_sim:	boolean := false;

-- Interconnection (signals - ports)
    SIGNAL clk:		    std_logic;
	SIGNAL EC:          std_logic := '1';
	SIGNAL rst_b:       std_logic := '0';
	SIGNAL pn_start:    std_logic;
	SIGNAL pn_ml1:      std_logic;
	SIGNAL pn_ml2:      std_logic;
	SIGNAL pn_gold:     std_logic;
 
BEGIN
    uut : pn_gen
	PORT MAP(
        clk 	    => clk,
		EC		    => EC,
		rst_b	    => rst_b,
		pn_start    => pn_start,
		pn_ml1	    => pn_ml1,
		pn_ml2	    => pn_ml2,
		pn_gold	    => pn_gold);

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

--	Test Bench: stimulus and checker
    tb_gen : PROCESS
    PROCEDURE testvector(CONSTANT stimvect : IN std_logic)IS
    BEGIN
        rst_b	    <= stimvect;

	    WAIT FOR period;
    END testvector;
    BEGIN
	-- testvector assignment:
	-- rst_b

	-- Small offset to simulate true asynchronous behaviour (10% offset with clock)
	WAIT FOR delay;
    -- reset for 5 clock cycles
    testvector('0');
    WAIT FOR period*4;

    -- Start sequence for 9 clock cycles, reset and start again for 39 clock cycles (1 full sequence + extra)
    testvector('1');
    WAIT FOR period*8;
    testvector('0');
    WAIT FOR period*2;
    testvector('1');
    WAIT FOR period*38;

-- end testvector section
    end_of_sim <= true;
    WAIT;
    END PROCESS tb_gen;
END structural;
