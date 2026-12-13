---------------------------
--| Simon Huijsman	    |--
--| 11/12/2026		    |--
---------------------------
--#   DATA LINK LAYER   #--
-->	     TESTBENCH	    <--
---------------------------

-- SIMULATION_TIME: 35000ns (11 * 31 * 100ns)

-- Library
LIBRARY ieee;
USE ieee.std_logic_1164.ALL;
USE ieee.std_logic_unsigned.ALL;

ENTITY Data_Layer_test IS
END Data_Layer_test;

ARCHITECTURE structural OF Data_Layer_test IS 

-- Unit Under Test: uut
    COMPONENT Data_Layer
	    PORT(clk:		IN  std_logic;
             EC:        IN  std_logic;
		     rst_b:     IN  std_logic;
		     pn_start:  IN  std_logic;
		     data:      IN  std_logic_vector(3 DOWNTO 0);
		     sd_out:    OUT std_logic);
    END COMPONENT;

  FOR uut: Data_Layer USE ENTITY work.Data_Layer(behaviour);
 
    CONSTANT period:	    time := 100 ns;
	CONSTANT delay:		    time :=  10 ns;

	SIGNAL   end_of_sim:	boolean := false;

-- Interconnection (signals - ports)
    SIGNAL clk:		    std_logic;
	SIGNAL EC:          std_logic := '1';
	SIGNAL rst_b:       std_logic := '0';
	SIGNAL pn_start:    std_logic := '0';
	SIGNAL data:        std_logic_vector(3 DOWNTO 0) := "1010";
	SIGNAL sd_out:      std_logic;
 
BEGIN
    uut : Data_Layer
	PORT MAP(
        clk 	    => clk,
		EC		    => EC,
		rst_b	    => rst_b,
		pn_start    => pn_start,
		data	    => data,
		sd_out	    => sd_out);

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
    PROCEDURE testvector(CONSTANT stimvect : IN std_logic_vector(1 DOWNTO 0))IS
    BEGIN
        rst_b    <= stimvect(0);
	    pn_start <= stimvect(1);
	    WAIT FOR period;
    END testvector;
    BEGIN
	-- testvector assignment:
	-- Bit 0: rst_b
	-- Bit 1: pn_start
    -- data gets its value from the signal declaration above (data := "1010")

	-- Small offset to simulate true asynchronous behaviour (10% offset with clock)
	WAIT FOR delay;
    -- reset for 5 clock cycles
    testvector("00");
    WAIT FOR period*4;

    -- Activate pn_start for 1 clock cycle each 31 clock cycles (31 chips per bit)
    FOR i IN 0 TO 10 LOOP    -- loop through one complete data sequence (11 bits)
        testvector("11");
        testvector("01");
        WAIT FOR period*29;
    END LOOP;
    testvector("01");
    WAIT FOR period*2;

-- end testvector section
    end_of_sim <= true;
    WAIT;
    END PROCESS tb_gen;
END structural;
