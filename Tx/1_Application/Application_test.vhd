---------------------------
--| Simon Huijsman      |--
--| 23/11/2026          |--
---------------------------
--#  APPLICATION LAYER  #--
-->      TESTBENCH      <--
---------------------------

-- Testbench for the App_Layer entity.
-- Observe data, seg_out, and an_out while the reset and button stimuli run.

LIBRARY ieee;
USE ieee.std_logic_1164.ALL;

ENTITY App_Layer_test IS
END App_Layer_test;

ARCHITECTURE structural OF App_Layer_test IS

-- Unit Under Test: uut
	COMPONENT App_Layer
		PORT(
			clk:      IN  std_logic;
			EC:       IN  std_logic;
			rst_b:    IN  std_logic;
			btn_up:   IN  std_logic;
			btn_down: IN  std_logic;
			data:     OUT std_logic_vector(3 DOWNTO 0);
			seg_out:  OUT std_logic_vector(7 DOWNTO 0);
			an_out:   OUT std_logic_vector(7 DOWNTO 0)
		);
	END COMPONENT;

	FOR uut: App_Layer USE ENTITY work.App_Layer(behaviour);

	CONSTANT period:	    time := 100 ns;
	CONSTANT delay:		    time :=  10 ns;
	SIGNAL   end_of_sim:	boolean := false;

-- Interconnection (signals - ports)
	SIGNAL clk:        std_logic := '0';
	SIGNAL EC:         std_logic := '1';
	SIGNAL rst_b:      std_logic := '0';
	SIGNAL btn_up:     std_logic := '0';
	SIGNAL btn_down:   std_logic := '0';
	SIGNAL data:       std_logic_vector(3 DOWNTO 0);
	SIGNAL seg_out:    std_logic_vector(7 DOWNTO 0);
	SIGNAL an_out:     std_logic_vector(7 DOWNTO 0);

BEGIN
	uut: App_Layer
		PORT MAP(
			clk      => clk,
			EC       => EC,
			rst_b    => rst_b,
			btn_up   => btn_up,
			btn_down => btn_down,
			data     => data,
			seg_out  => seg_out,
			an_out   => an_out
		);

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

-- Test Bench: stimulus generator
	tb_gen: PROCESS
    PROCEDURE testvector(CONSTANT stimvect : IN std_logic_vector(2 DOWNTO 0))IS
	BEGIN
	    rst_b	    <= stimvect(0);
        btn_up	    <= stimvect(1);
        btn_down	<= stimvect(2);
	    WAIT FOR period;
    END testvector;
    BEGIN
	-- testvector assignment:
	-- Bit 0: rst_b (active low reset)
    -- Bit 1: btn_up (active high)
    -- Bit 2: btn_down (active high)

	-- Small offset to simulate true asynchronous behaviour (10% offset with clock)
	WAIT FOR delay;

    --reset for 5 clock cycles
    testvector("000");
    WAIT FOR period*4;

-- change testvector values to test the entity
	testvector("011");
	WAIT FOR period*20;
	testvector("001");
	WAIT FOR period*8;
    testvector("101");	
	WAIT FOR period*20;
    testvector("001");
	WAIT FOR period;
	testvector("011");
    WAIT FOR period*10;
    testvector("000");
    WAIT FOR period*2;
    testvector("001");
    WAIT FOR period*3;

-- end testvector section
    end_of_sim <= true;
		WAIT;
	END PROCESS tb_gen;

END structural;
