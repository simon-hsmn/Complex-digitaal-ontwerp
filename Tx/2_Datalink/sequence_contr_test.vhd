---------------------------
--| Simon Huijsman	    |--
--| 23/11/2026		    |--
---------------------------
--# SEQUENCE CONTROLLER #--
-->	     TESTBENCH	    <--
---------------------------

-- SIMULATION_TIME: 4500ns

-- Library
LIBRARY ieee;
USE ieee.std_logic_1164.ALL;
USE ieee.std_logic_unsigned.ALL;

ENTITY sequence_contr_test IS
END sequence_contr_test;

ARCHITECTURE structural OF sequence_contr_test IS 

-- Unit Under Test: uut
    COMPONENT seq_contr
	    PORT(clk:		IN  std_logic;
             EC:        IN  std_logic;
		     rst_b:     IN  std_logic;
		     pn_start:  IN  std_logic;
		     ld:        OUT std_logic;
		     sh:        OUT std_logic);
    END COMPONENT;

  FOR uut: seq_contr USE ENTITY work.seq_contr(behaviour);
 
    CONSTANT period:	    time := 100 ns;
	CONSTANT delay:		    time :=  10 ns;
	SIGNAL   end_of_sim:	boolean := false;

-- Interconnection (signals - ports)
    SIGNAL clk:		    std_logic;
    SIGNAL EC:		    std_logic;
    SIGNAL rst_b:	    std_logic;
    SIGNAL pn_start:	std_logic;
    SIGNAL ld:		    std_logic;
    SIGNAL sh:		    std_logic;
 
BEGIN
    uut : seq_contr
	PORT MAP(
        clk 	    => clk,
		EC		    => EC,
		rst_b	    => rst_b,
		pn_start	=> pn_start,
		ld		    => ld,
		sh		    => sh);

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
    PROCEDURE testvector(CONSTANT stimvect : IN std_logic_vector(1 DOWNTO 0))IS
    BEGIN
        rst_b	    <= stimvect(0);
	    pn_start	<= stimvect(1);
	    WAIT FOR period;
    END testvector;
    BEGIN
	-- testvector assignment:
	-- Bit 0: rst_b
	-- Bit 1: pn_start

	-- Small offset to simulate true asynchronous behaviour (10% offset with clock)
	WAIT FOR delay;
    -- reset for 5 clock cycles
    testvector("00"); -- reset active, pn_start inactive
    WAIT FOR period*4;

    -- change testvector values to test the entity
    testvector("10");
    testvector("11");
    testvector("10");
    WAIT FOR period*15;
    testvector("11");
    testvector("10");
    WAIT FOR period*5;
    testvector("11");
    testvector("10");
    WAIT FOR period*5;
    testvector("00");
    testvector("10");
    WAIT FOR period*15;

-- end testvector section
    end_of_sim <= true;
    WAIT;
    END PROCESS tb_gen;
END structural;