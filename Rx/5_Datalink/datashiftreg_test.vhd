---------------------------
--| Simon Huijsman	    |--
--| 14/12/2026		    |--
---------------------------
--#      DATA SHIFT     #--
--#       REGISTER      #--
-->	     TESTBENCH	    <--
---------------------------

-- SIMULATION_TIME: 9800ns (5 + 44 + 44 + 5 = 98 clock cycles)

-- Library
LIBRARY ieee;
USE ieee.std_logic_1164.ALL;
USE ieee.std_logic_unsigned.ALL;

-- Two frames are shifted in, one bit every 4 clock cycles (bit_sample high during 1 clock cycle).
-- Between the bit_sample pulses databit changes, but that bit may NOT be shifted in.
--  frame 1: 0111110 1010  -> data = "01111101010" at the end
--  frame 2: 0111110 0101  -> data = "01111100101" at the end

ENTITY datashiftreg_test IS
END datashiftreg_test;

ARCHITECTURE structural OF datashiftreg_test IS 

-- Unit Under Test: uut
    COMPONENT datashiftreg
	    PORT(clk:		    IN  std_logic;
             EC:            IN  std_logic;
		     rst_b:         IN  std_logic;
		     bit_sample:    IN  std_logic;
		     databit:       IN  std_logic;
		     data:          OUT std_logic_vector(10 DOWNTO 0));
    END COMPONENT;

  FOR uut: datashiftreg USE ENTITY work.datashiftreg(behaviour);
 
    CONSTANT period:	    time := 100 ns;
	CONSTANT delay:		    time :=  10 ns;
    CONSTANT frame1:        std_logic_vector(10 DOWNTO 0) := "01111101010";
    CONSTANT frame2:        std_logic_vector(10 DOWNTO 0) := "01111100101";
	SIGNAL   end_of_sim:	boolean := false;

-- Interconnection (signals - ports)
    SIGNAL clk:		        std_logic;
	SIGNAL EC:              std_logic := '1';
	SIGNAL rst_b:           std_logic := '0';
	SIGNAL bit_sample:      std_logic := '0';
	SIGNAL databit:         std_logic := '0';
	SIGNAL data:            std_logic_vector(10 DOWNTO 0);
 
BEGIN
    uut : datashiftreg
	PORT MAP(
        clk 	        => clk,
		EC		        => EC,
		rst_b	        => rst_b,
		bit_sample      => bit_sample,
		databit         => databit,
		data	        => data);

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
	    bit_sample  <= stimvect(1);
	    databit     <= stimvect(2);
	    WAIT FOR period;
    END testvector;
    -- one bit: shift it in, then 3 clock cycles with the opposite value (may not be shifted in)
    PROCEDURE shift_bit(CONSTANT b : IN std_logic)IS
    BEGIN
        testvector(b & "11");
        testvector((NOT b) & "01");
        WAIT FOR period*2;
    END shift_bit;
    BEGIN
	-- testvector assignment:
	-- Bit 0: rst_b
	-- Bit 1: bit_sample
	-- Bit 2: databit

	-- Small offset to simulate true asynchronous behaviour (10% offset with clock)
	WAIT FOR delay;
    -- reset for 5 clock cycles
    testvector("000");
    WAIT FOR period*4;

    -- frame 1 (MSB first)
    FOR i IN 10 DOWNTO 0 LOOP shift_bit(frame1(i)); END LOOP;
    -- expected: data = 01111101010
    -- frame 2
    FOR i IN 10 DOWNTO 0 LOOP shift_bit(frame2(i)); END LOOP;
    -- expected: data = 01111100101
    testvector("001");
    WAIT FOR period*4;

-- end testvector section
    end_of_sim <= true;
    WAIT;
    END PROCESS tb_gen;
END structural;
