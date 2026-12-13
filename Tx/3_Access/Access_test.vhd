---------------------------
--| Simon Huijsman	    |--
--| 11/12/2026		    |--
---------------------------
--#     ACCESS LAYER    #--
-->	     TESTBENCH	    <--
---------------------------

-- SIMULATION_TIME: 7700ns

-- Library
LIBRARY ieee;
USE ieee.std_logic_1164.ALL;
USE ieee.std_logic_unsigned.ALL;

ENTITY Access_Layer_test IS
END Access_Layer_test;

ARCHITECTURE structural OF Access_Layer_test IS 

-- Unit Under Test: uut
    COMPONENT Access_Layer
	    PORT(clk:		    IN  std_logic;
             EC:            IN  std_logic;
		     rst_b:         IN  std_logic;
		     sd_in:         IN  std_logic;
		     pn_sel:        IN  std_logic_vector(1 DOWNTO 0);
		     pn_start:      OUT std_logic;
		     sdo_spread:    OUT std_logic);
    END COMPONENT;

  FOR uut: Access_Layer USE ENTITY work.Access_Layer(behaviour);
 
    CONSTANT period:	    time := 100 ns;
	CONSTANT delay:		    time :=  10 ns;

	SIGNAL   end_of_sim:	boolean := false;

-- Interconnection (signals - ports)
    SIGNAL clk:		        std_logic;
	SIGNAL EC:              std_logic := '1';
	SIGNAL rst_b:           std_logic := '0';
	SIGNAL sd_in:           std_logic := '0';
	SIGNAL pn_sel:          std_logic_vector(1 DOWNTO 0) := "11";
	SIGNAL pn_start:        std_logic;
	SIGNAL sdo_spread:      std_logic;
 
BEGIN
    uut : Access_Layer
	PORT MAP(
        clk 	        => clk,
		EC		        => EC,
		rst_b	        => rst_b,
		sd_in	        => sd_in,
		pn_sel	        => pn_sel,
		pn_start        => pn_start,
		sdo_spread      => sdo_spread);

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
        rst_b	    <= stimvect(0);
	    sd_in	    <= stimvect(1);
        -- pn_sel is set at the signal declaration (line 44) and is not changed during the test itself
	    WAIT FOR period;
    END testvector;
    BEGIN
	-- testvector assignment:
	-- Bit 0: rst_b
	-- Bit 1: sd_in

	-- Small offset to simulate true asynchronous behaviour (10% offset with clock)
	WAIT FOR delay;
    -- reset for 5 clock cycles
    testvector("00");
    WAIT FOR period*4;

    -- First pull a full sequence of 31 chips for a '0' sd_in data bit
    testvector("01");
    WAIT FOR period*30;
    -- Now pull a full sequence of 31 chips for a '1' sd_in data bit (inverse of the previous sequence)
    testvector("11");
    WAIT FOR period*30;
    -- At last, test reset handling
    testvector("01");
    WAIT FOR period*5;
    testvector("00");
    testvector("01");
    WAIT FOR period*2;

-- end testvector section
    end_of_sim <= true;
    WAIT;
    END PROCESS tb_gen;
END structural;
