---------------------------
--| Simon Huijsman	    |--
--| 11/12/2026		    |--
---------------------------
--#   TRANSMITTER TOP   #--
-->	     TESTBENCH	    <--
---------------------------

-- SIMULATION_TIME: 55500ns (118 + 96 + 341 = 555 clock cycles)

-- Library
LIBRARY ieee;
USE ieee.std_logic_1164.ALL;
USE ieee.std_logic_unsigned.ALL;

ENTITY Transmitter_test IS
END Transmitter_test;

ARCHITECTURE structural OF Transmitter_test IS 

-- Unit Under Test: uut
    COMPONENT Transmitter
	    PORT(clk:		IN  std_logic;
             EC:        IN  std_logic;
		     rst_b:     IN  std_logic;
		     btn_up:    IN  std_logic;
		     btn_down:  IN  std_logic;
		     pn_sel:    IN  std_logic_vector(1 DOWNTO 0);
		     sdo_spread:OUT std_logic;
		     seg_out:   OUT std_logic_vector(7 DOWNTO 0);
		     an_out:    OUT std_logic_vector(7 DOWNTO 0));
    END COMPONENT;

  FOR uut: Transmitter USE ENTITY work.Transmitter(behaviour);
 
    CONSTANT period:	    time := 100 ns;
	CONSTANT delay:		    time :=  10 ns;

    SIGNAL   end_of_sim:	boolean := false;

-- Interconnection (signals - ports)
    SIGNAL clk:		    std_logic;
    SIGNAL EC:          std_logic := '1';
	SIGNAL rst_b:       std_logic := '0';
	SIGNAL btn_up:      std_logic := '0';
	SIGNAL btn_down:    std_logic := '0';
	SIGNAL pn_sel:      std_logic_vector(1 DOWNTO 0) := "11";
	SIGNAL sdo_spread:  std_logic;
	SIGNAL seg_out:     std_logic_vector(7 DOWNTO 0);
	SIGNAL an_out:      std_logic_vector(7 DOWNTO 0);
 
BEGIN
    uut : Transmitter
	PORT MAP(
        clk 	    => clk,
		EC		    => EC,
		rst_b	    => rst_b,
		btn_up	    => btn_up,
		btn_down    => btn_down,
		pn_sel	    => pn_sel,
		sdo_spread  => sdo_spread,
		seg_out	    => seg_out,
		an_out	    => an_out);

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
        rst_b	    <= stimvect(0);
	    btn_up	    <= stimvect(1);
        btn_down    <= stimvect(2);
        -- pn_sel is set at the signal declaration (line 47) and is not changed during the test itself
	    WAIT FOR period;
    END testvector;
    BEGIN
	-- testvector assignment:
	-- Bit 0: rst_b
	-- Bit 1: btn_up
    -- Bit 2: btn_down

    -- Small offset to simulate true asynchronous behaviour (10% offset with clock)
	WAIT FOR delay;
    -- reset for 5 clock cycles
    testvector("000");
    WAIT FOR period*4;

    -- Hold button up for 50 clock cycles
    testvector("011");
    WAIT FOR period*49;

    -- reset
    testvector("000");
    WAIT FOR period;

    -- Hold button down for 50 clock cycles
    testvector("101");
    WAIT FOR period*49;
    testvector("001");
    WAIT FOR period*10;
    -- press down 3 more times
    FOR i IN 0 TO 2 LOOP
        testvector("101");
        WAIT FOR period*20;
        testvector("001");
        WAIT FOR period*10;
    END LOOP;

    -- Check if the output gives us the correct output (preamble + data, should be 0111110 1100)
    WAIT FOR period*11*31;

-- end testvector section
    end_of_sim <= true;
    WAIT;
    END PROCESS tb_gen;
END structural;
