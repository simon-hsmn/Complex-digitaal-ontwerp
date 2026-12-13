---------------------------
--| Simon Huijsman	    |--
--| 11/12/2026		    |--
---------------------------
--#    DATA REGISTER    #--
-->	     TESTBENCH	    <--
---------------------------

-- SIMULATION_TIME: 6000ns

-- Library
LIBRARY ieee;
USE ieee.std_logic_1164.ALL;
USE ieee.std_logic_unsigned.ALL;


ENTITY datareg_test IS
END datareg_test;

ARCHITECTURE structural OF datareg_test IS 

-- Unit Under Test: uut
    COMPONENT datareg
	    PORT(clk:		IN  std_logic;
             EC:        IN  std_logic;
		     rst_b:     IN  std_logic;
		     ld:        IN  std_logic;
		     sh:        IN  std_logic;
		     data:      IN  std_logic_vector(3 DOWNTO 0);
		     sdo:       OUT std_logic);
    END COMPONENT;

  FOR uut: datareg USE ENTITY work.datareg(behaviour);
 
    CONSTANT period:	    time := 100 ns;
	CONSTANT delay:		    time :=  10 ns;

	SIGNAL   end_of_sim:	boolean := false;

-- Interconnection (signals - ports)
    SIGNAL clk:		    std_logic;
	SIGNAL EC:          std_logic := '1';
	SIGNAL rst_b:       std_logic := '0';
	SIGNAL ld:          std_logic := '0';
	SIGNAL sh:          std_logic := '0';
	SIGNAL data:        std_logic_vector(3 DOWNTO 0) := "1011";
	SIGNAL sdo:         std_logic;
 
BEGIN
    uut : datareg
	PORT MAP(
        clk 	    => clk,
		EC		    => EC,
		rst_b	    => rst_b,
		ld	        => ld,
		sh	        => sh,
		data	    => data,
		sdo	        => sdo);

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

--	Test Bench: TVI-generator and checker
    tb_gen : PROCESS
    PROCEDURE testvector(CONSTANT stimvect : IN std_logic_vector(2 DOWNTO 0))IS
    BEGIN
        rst_b   <= stimvect(0);
	    ld	    <= stimvect(1);
	    sh	    <= stimvect(2);
	    WAIT FOR period;
    END testvector;
    BEGIN
	-- testvector assignment:
	-- Bit 0: rst_b
	-- Bit 1: ld
	-- Bit 2: sh

	-- Small offset to simulate true asynchronous behaviour (10% offset with clock)
	WAIT FOR delay;
    -- reset for 5 clock cycles
    testvector("000");
    WAIT FOR period*4;

    -- load data once, then check every bit and shift
    testvector("110");
    testvector("101");
    WAIT FOR period*9;
    -- reset and load again
    testvector("001");
    testvector("110");
    -- now shift once and wait for 30 clock cycles to simulate real behaviour (31 chips per bit)
    testvector("101");
    testvector("100");
    WAIT FOR period*29;
    testvector("101");
    testvector("100");
    WAIT FOR period*9;

-- end testvector section
    end_of_sim <= true;
    WAIT;
    END PROCESS tb_gen;
END structural;
