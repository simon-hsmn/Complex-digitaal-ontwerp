---------------------------
--| Simon Huijsman	    |--
--| 14/12/2026		    |--
---------------------------
--#     RECEIVER TOP    #--
-->	     TESTBENCH	    <--
---------------------------

-- SIMULATION_TIME: 13109000ns (8 + 7 + 6 * 21824 + 128 = 131087 clock cycles)

-- Library
LIBRARY ieee;
USE ieee.std_logic_1164.ALL;
USE ieee.std_logic_unsigned.ALL;

-- The testbench makes the clock enable (EC) itself: EC is high during 1 clock cycle every 'div' clock cycles
-- (on the board the 10-bit clock divider gives div = 1024; here div = 4 to keep the simulation short).
-- The chips are sent like the transmitter with the gold code (pn_sel = 11): every chip lasts 16 EC periods
-- (= 16 * div clock cycles), so the receiver samples every chip 16 times, just like on the board.
-- With div = 4: one chip = 64, one bit = 31 * 64 = 1984, one frame = 11 bits = 21824 clock cycles.
-- First 3 frames with the value 9 are sent, then 3 frames with the value C.
-- What to look at:
--  * EC:      a pulse every 4 clock cycles
--  * seg_out: 0 after the reset, 9 after the second frame with 9 (10010000), C after the second frame with C (11000110)
--  * an_out:  11111110 (only digit 0 is on)

ENTITY Receiver_test IS
END Receiver_test;

ARCHITECTURE structural OF Receiver_test IS 

-- Unit Under Test: uut
    COMPONENT Receiver
	    PORT(clk:		    IN  std_logic;
             EC:            IN  std_logic;
		     rst_b:         IN  std_logic;
		     sdi_spread:    IN  std_logic;
		     pn_sel:        IN  std_logic_vector(1 DOWNTO 0);
		     seg_out:       OUT std_logic_vector(7 DOWNTO 0);
		     an_out:        OUT std_logic_vector(7 DOWNTO 0));
    END COMPONENT;

  FOR uut: Receiver USE ENTITY work.Receiver(behaviour);
 
    CONSTANT period:	    time := 100 ns;
	CONSTANT delay:		    time :=  10 ns;
    CONSTANT div:           natural := 4;                   -- EC every 'div' clock cycles (1024 on the board)
    CONSTANT chip_time:     time := 16 * div * period;      -- one chip = 16 EC periods
    CONSTANT code:          std_logic_vector(30 DOWNTO 0) := "0100011000100100000100011101101";    -- gold code, first chip left
	SIGNAL   end_of_sim:	boolean := false;

-- Interconnection (signals - ports)
    SIGNAL clk:		        std_logic;
    SIGNAL EC:              std_logic := '0';
	SIGNAL rst_b:           std_logic := '0';
	SIGNAL sdi_spread:      std_logic := '0';
	SIGNAL pn_sel:          std_logic_vector(1 DOWNTO 0) := "11";    -- gold code
	SIGNAL seg_out:         std_logic_vector(7 DOWNTO 0);
	SIGNAL an_out:          std_logic_vector(7 DOWNTO 0);
 
BEGIN
    uut : Receiver
	PORT MAP(
        clk 	        => clk,
        EC              => EC,
		rst_b	        => rst_b,
		sdi_spread      => sdi_spread,
		pn_sel	        => pn_sel,
		seg_out	        => seg_out,
		an_out	        => an_out);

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

    -- Clock enable: high during 1 clock cycle every 'div' clock cycles (like the clock divider)
    enable : PROCESS
    BEGIN
       EC <= '0';
       WAIT FOR delay;
       LOOP
       EC <= '1';
       WAIT FOR period;
       EC <= '0';
       WAIT FOR period*(div-1);
       EXIT WHEN end_of_sim;
       END LOOP;
       WAIT;
    END PROCESS enable;

--	Test Bench: TVI-generator
    tb_gen : PROCESS
    -- one bit: 31 chips (bit XOR PN code), every chip lasts chip_time
    PROCEDURE send_bit(CONSTANT b : IN std_logic)IS
    BEGIN
        FOR c IN 30 DOWNTO 0 LOOP
            sdi_spread <= b XOR code(c);
            WAIT FOR chip_time;
        END LOOP;
    END send_bit;
    -- 3 frames with the given value (preamble 0111110 + value, MSB first)
    PROCEDURE send_frames(CONSTANT value : IN std_logic_vector(3 DOWNTO 0))IS
        VARIABLE frame: std_logic_vector(10 DOWNTO 0);
    BEGIN
        frame := "0111110" & value;
        FOR f IN 1 TO 3 LOOP
            FOR i IN 10 DOWNTO 0 LOOP
                send_bit(frame(i));
            END LOOP;
        END LOOP;
    END send_frames;
    BEGIN
	-- Small offset to simulate true asynchronous behaviour (10% offset with clock)
	WAIT FOR delay;
    -- reset for 8 clock cycles (the reset only works when EC is high, so at least 2 EC pulses)
    rst_b <= '0';
    WAIT FOR period*8;
    rst_b <= '1';
    WAIT FOR period*7;      -- the transmitter starts at a random moment
    -- expected: display shows 0

    send_frames("1001");    -- value 9
    -- expected: display shows 9
    send_frames("1100");    -- value C
    WAIT FOR chip_time*2;   -- time to decide the last bit
    -- expected: display shows C

-- end testvector section
    end_of_sim <= true;
    WAIT;
    END PROCESS tb_gen;
END structural;