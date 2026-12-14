---------------------------
--| Simon Huijsman	    |--
--| 14/12/2026		    |--
---------------------------
--#     RECEIVER TOP    #--
-->	     TESTBENCH	    <--
---------------------------

-- SIMULATION_TIME: 3278000ns (5 + 7 + 6 * 5456 + 32 = 32780 clock cycles)

-- Library
LIBRARY ieee;
USE ieee.std_logic_1164.ALL;
USE ieee.std_logic_unsigned.ALL;

-- The testbench sends frames like the transmitter with the gold code (pn_sel = 11): first 3 frames with the
-- value 9, then 3 frames with the value C. Every chip lasts 16 clock cycles (the receiver has no clock divider),
-- one bit = 496 clock cycles, one frame = 5456 clock cycles (545.6 us).
-- What to look at:
--  * databit: the received bits
--  * seg_out: shows 9 after the second frame with 9 (10010000), C after the second frame with C (11000110)

ENTITY Receiver_test IS
END Receiver_test;

ARCHITECTURE structural OF Receiver_test IS 

-- Unit Under Test: uut
    COMPONENT Receiver
	    PORT(clk:		    IN  std_logic;
		     rst_b:         IN  std_logic;
		     sdi_spread:    IN  std_logic;
		     pn_sel:        IN  std_logic_vector(1 DOWNTO 0);
		     databit:       OUT std_logic;
		     seg_out:       OUT std_logic_vector(7 DOWNTO 0);
		     an_out:        OUT std_logic_vector(7 DOWNTO 0));
    END COMPONENT;

  FOR uut: Receiver USE ENTITY work.Receiver(behaviour);
 
    CONSTANT period:	    time := 100 ns;
	CONSTANT delay:		    time :=  10 ns;
    CONSTANT code:          std_logic_vector(30 DOWNTO 0) := "0100011000100100000100011101101";    -- gold code, first chip left
	SIGNAL   end_of_sim:	boolean := false;

-- Interconnection (signals - ports)
    SIGNAL clk:		        std_logic;
	SIGNAL rst_b:           std_logic := '0';
	SIGNAL sdi_spread:      std_logic := '0';
	SIGNAL pn_sel:          std_logic_vector(1 DOWNTO 0) := "11";    -- gold code
	SIGNAL databit:         std_logic;
	SIGNAL seg_out:         std_logic_vector(7 DOWNTO 0);
	SIGNAL an_out:          std_logic_vector(7 DOWNTO 0);
 
BEGIN
    uut : Receiver
	PORT MAP(
        clk 	        => clk,
		rst_b	        => rst_b,
		sdi_spread      => sdi_spread,
		pn_sel	        => pn_sel,
		databit         => databit,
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

--	Test Bench: TVI-generator
    tb_gen : PROCESS
    -- one bit: 31 chips (bit XOR PN code), every chip lasts 16 clock cycles
    PROCEDURE send_bit(CONSTANT b : IN std_logic)IS
    BEGIN
        FOR c IN 30 DOWNTO 0 LOOP
            sdi_spread <= b XOR code(c);
            WAIT FOR period*16;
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
    -- reset for 5 clock cycles
    rst_b <= '0';
    WAIT FOR period*5;
    rst_b <= '1';
    WAIT FOR period*7;      -- the transmitter starts at a random moment

    send_frames("1001");    -- value 9
    -- expected: display shows 9
    send_frames("1100");    -- value C
    WAIT FOR period*32;     -- time to decide the last bit
    -- expected: display shows C

-- end testvector section
    end_of_sim <= true;
    WAIT;
    END PROCESS tb_gen;
END structural;
