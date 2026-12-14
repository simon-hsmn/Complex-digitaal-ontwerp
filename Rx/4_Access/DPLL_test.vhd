---------------------------
--| Simon Huijsman	    |--
--| 14/12/2026		    |--
---------------------------
--#         DPLL        #--
-->	     TESTBENCH	    <--
---------------------------

-- SIMULATION_TIME: 58200ns (5 + 192 + 216 + 168 = 581 clock cycles)

-- Library
LIBRARY ieee;
USE ieee.std_logic_1164.ALL;
USE ieee.std_logic_unsigned.ALL;

-- The receiver has no clock divider: EC is always '1', so one chip lasts 16 clock cycles (the transmitter
-- divides by 16). The input toggles every chip (1010...), so there is a transition (extb) at every chip.
--  part 1: chips of 16 clock cycles (same speed as the receiver)  -> chip_sample every 16 clock cycles
--  part 2: chips of 18 clock cycles (transmitter too slow)        -> the DPLL makes the period longer
--  part 3: chips of 14 clock cycles (transmitter too fast)        -> the DPLL makes the period shorter
-- Look at the distance between the chip_sample pulses and where they are in the chip (in the middle).

ENTITY dpll_test IS
END dpll_test;

ARCHITECTURE structural OF dpll_test IS 

-- Unit Under Test: uut
    COMPONENT dpll
	    PORT(clk:		    IN  std_logic;
             EC:            IN  std_logic;
		     rst_b:         IN  std_logic;
		     sdi_spread:    IN  std_logic;
		     extb_out:      OUT std_logic;
		     chip_sample:   OUT std_logic;
		     chip_sample1:  OUT std_logic;
		     chip_sample2:  OUT std_logic);
    END COMPONENT;

  FOR uut: dpll USE ENTITY work.dpll(behaviour);
 
    CONSTANT period:	    time := 100 ns;
	CONSTANT delay:		    time :=  10 ns;
	SIGNAL   end_of_sim:	boolean := false;

-- Interconnection (signals - ports)
    SIGNAL clk:		        std_logic;
	SIGNAL EC:              std_logic := '1';
	SIGNAL rst_b:           std_logic := '0';
	SIGNAL sdi_spread:      std_logic := '0';
	SIGNAL extb_out:        std_logic;
	SIGNAL chip_sample:     std_logic;
	SIGNAL chip_sample1:    std_logic;
	SIGNAL chip_sample2:    std_logic;
 
BEGIN
    uut : dpll
	PORT MAP(
        clk 	        => clk,
		EC		        => EC,
		rst_b	        => rst_b,
		sdi_spread      => sdi_spread,
		extb_out        => extb_out,
		chip_sample     => chip_sample,
		chip_sample1    => chip_sample1,
		chip_sample2    => chip_sample2);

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
        rst_b       <= stimvect(0);
	    sdi_spread  <= stimvect(1);
	    WAIT FOR period;
    END testvector;
    BEGIN
	-- testvector assignment:
	-- Bit 0: rst_b
	-- Bit 1: sdi_spread

	-- Small offset to simulate true asynchronous behaviour (10% offset with clock)
	WAIT FOR delay;
    -- reset for 5 clock cycles
    testvector("00");
    WAIT FOR period*4;

    -- part 1: 12 chips of 16 clock cycles (1010...)
    FOR i IN 0 TO 5 LOOP
        testvector("11");
        WAIT FOR period*15;
        testvector("01");
        WAIT FOR period*15;
    END LOOP;

    -- part 2: 12 chips of 18 clock cycles (transmitter too slow)
    FOR i IN 0 TO 5 LOOP
        testvector("11");
        WAIT FOR period*17;
        testvector("01");
        WAIT FOR period*17;
    END LOOP;

    -- part 3: 12 chips of 14 clock cycles (transmitter too fast)
    FOR i IN 0 TO 5 LOOP
        testvector("11");
        WAIT FOR period*13;
        testvector("01");
        WAIT FOR period*13;
    END LOOP;

-- end testvector section
    end_of_sim <= true;
    WAIT;
    END PROCESS tb_gen;
END structural;
