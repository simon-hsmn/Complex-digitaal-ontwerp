---------------------------
--| Simon Huijsman	    |--
--| 14/12/2026		    |--
---------------------------
--#      CORRELATOR     #--
-->	     TESTBENCH	    <--
---------------------------

-- SIMULATION_TIME: 32000ns (5 + 5 * 62 + 5 = 320 clock cycles)

-- Library
LIBRARY ieee;
USE ieee.std_logic_1164.ALL;
USE ieee.std_logic_unsigned.ALL;

-- Every despread chip takes 2 clock cycles: one with chip_sample2 high (the chip is counted) and one without.
-- A bit has 31 chips, bit_sample is high at the last chip: then the counter decides the data bit.
--  bit 1: 31 x '1'               -> databit = 1
--  bit 2: 31 x '0'               -> databit = 0
--  bit 3: 20 x '1' and 11 x '0'  -> databit = 1 (majority)
--  bit 4: 10 x '1' and 21 x '0'  -> databit = 0
--  bit 5: 16 x '1' and 15 x '0'  -> databit = 1 (just enough)

ENTITY correlator_test IS
END correlator_test;

ARCHITECTURE structural OF correlator_test IS 

-- Unit Under Test: uut
    COMPONENT correlator
	    PORT(clk:		    IN  std_logic;
             EC:            IN  std_logic;
		     rst_b:         IN  std_logic;
		     bit_sample:    IN  std_logic;
		     chip_sample2:  IN  std_logic;
		     sdi_despread:  IN  std_logic;
		     databit:       OUT std_logic);
    END COMPONENT;

  FOR uut: correlator USE ENTITY work.correlator(behaviour);
 
    CONSTANT period:	    time := 100 ns;
	CONSTANT delay:		    time :=  10 ns;
	SIGNAL   end_of_sim:	boolean := false;

-- Interconnection (signals - ports)
    SIGNAL clk:		        std_logic;
	SIGNAL EC:              std_logic := '1';
	SIGNAL rst_b:           std_logic := '0';
	SIGNAL bit_sample:      std_logic := '0';
	SIGNAL chip_sample2:    std_logic := '0';
	SIGNAL sdi_despread:    std_logic := '0';
	SIGNAL databit:         std_logic;
 
BEGIN
    uut : correlator
	PORT MAP(
        clk 	        => clk,
		EC		        => EC,
		rst_b	        => rst_b,
		bit_sample      => bit_sample,
		chip_sample2    => chip_sample2,
		sdi_despread    => sdi_despread,
		databit	        => databit);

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
    PROCEDURE testvector(CONSTANT stimvect : IN std_logic_vector(3 DOWNTO 0))IS
    BEGIN
        rst_b           <= stimvect(0);
	    chip_sample2    <= stimvect(1);
	    bit_sample      <= stimvect(2);
	    sdi_despread    <= stimvect(3);
	    WAIT FOR period;
    END testvector;
    -- one bit of 31 chips: first 'ones' chips '1', then the rest '0'
    PROCEDURE send_bit(CONSTANT ones : IN natural)IS
    BEGIN
        FOR c IN 1 TO 31 LOOP
            IF c <= ones THEN
                IF c = 31 THEN testvector("1111"); ELSE testvector("1011"); END IF;
            ELSE
                IF c = 31 THEN testvector("0111"); ELSE testvector("0011"); END IF;
            END IF;
            testvector("0001");
        END LOOP;
    END send_bit;
    BEGIN
	-- testvector assignment:
	-- Bit 0: rst_b
	-- Bit 1: chip_sample2
	-- Bit 2: bit_sample
	-- Bit 3: sdi_despread

	-- Small offset to simulate true asynchronous behaviour (10% offset with clock)
	WAIT FOR delay;
    -- reset for 5 clock cycles
    testvector("0000");
    WAIT FOR period*4;

    send_bit(31);
    -- expected: databit = 1
    send_bit(0);
    -- expected: databit = 0
    send_bit(20);
    -- expected: databit = 1
    send_bit(10);
    -- expected: databit = 0
    send_bit(16);
    -- expected: databit = 1
    testvector("0001");
    WAIT FOR period*4;

-- end testvector section
    end_of_sim <= true;
    WAIT;
    END PROCESS tb_gen;
END structural;
