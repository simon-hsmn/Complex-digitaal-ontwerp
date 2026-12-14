---------------------------
--| Simon Huijsman	    |--
--| 14/12/2026		    |--
---------------------------
--#     PN GENERATOR    #--
--#      & BIT NCO      #--
-->	     TESTBENCH	    <--
---------------------------

-- SIMULATION_TIME: 31100ns (5 + 80 + 82 + 144 = 311 clock cycles)

-- Library
LIBRARY ieee;
USE ieee.std_logic_1164.ALL;
USE ieee.std_logic_unsigned.ALL;

-- Every chip takes 2 clock cycles: one with chip_sample high (one step of the generator) and one without.
-- full_seq is high during the last chip of every bit (once every 31 chips).
--  part 1 (gold code): 40 chips free running                   -> full_seq once every 31 chips
--  part 2 (gold code): seq_det in the middle of a bit           -> full_seq immediately in the next chip
--  part 3 (no PN code, pn_sel = 00), seq_det = data transition:
--     early in a bit (chip 9)  -> load the first chip: full_seq 30 chips later
--     late in a bit (chip 25)  -> load the last chip: full_seq immediately in the next chip

ENTITY pn_gen_nco_test IS
END pn_gen_nco_test;

ARCHITECTURE structural OF pn_gen_nco_test IS 

-- Unit Under Test: uut
    COMPONENT pn_gen_nco
	    PORT(clk:		    IN  std_logic;
             EC:            IN  std_logic;
		     rst_b:         IN  std_logic;
		     seq_det:       IN  std_logic;
		     chip_sample:   IN  std_logic;
		     pn_sel:        IN  std_logic_vector(1 DOWNTO 0);
		     full_seq:      OUT std_logic;
		     pn_ml1:        OUT std_logic;
		     pn_ml2:        OUT std_logic;
		     pn_gold:       OUT std_logic);
    END COMPONENT;

  FOR uut: pn_gen_nco USE ENTITY work.pn_gen_nco(behaviour);
 
    CONSTANT period:	    time := 100 ns;
	CONSTANT delay:		    time :=  10 ns;
	SIGNAL   end_of_sim:	boolean := false;

-- Interconnection (signals - ports)
    SIGNAL clk:		        std_logic;
	SIGNAL EC:              std_logic := '1';
	SIGNAL rst_b:           std_logic := '0';
	SIGNAL seq_det:         std_logic := '0';
	SIGNAL chip_sample:     std_logic := '0';
	SIGNAL pn_sel:          std_logic_vector(1 DOWNTO 0) := "11";    -- gold code
	SIGNAL full_seq:        std_logic;
	SIGNAL pn_ml1:          std_logic;
	SIGNAL pn_ml2:          std_logic;
	SIGNAL pn_gold:         std_logic;
 
BEGIN
    uut : pn_gen_nco
	PORT MAP(
        clk 	        => clk,
		EC		        => EC,
		rst_b	        => rst_b,
		seq_det         => seq_det,
		chip_sample     => chip_sample,
		pn_sel	        => pn_sel,
		full_seq        => full_seq,
		pn_ml1	        => pn_ml1,
		pn_ml2	        => pn_ml2,
		pn_gold	        => pn_gold);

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
	    chip_sample <= stimvect(1);
	    seq_det     <= stimvect(2);
	    WAIT FOR period;
    END testvector;
    -- one chip: 1 clock cycle with chip_sample high (seq_det = sync), 1 clock cycle low
    PROCEDURE step(CONSTANT sync : IN std_logic)IS
    BEGIN
        testvector(sync & "11");
        testvector("001");
    END step;
    BEGIN
	-- testvector assignment:
	-- Bit 0: rst_b
	-- Bit 1: chip_sample
	-- Bit 2: seq_det

	-- Small offset to simulate true asynchronous behaviour (10% offset with clock)
	WAIT FOR delay;
    -- reset for 5 clock cycles (generator starts in the last chip: full_seq high)
    testvector("000");
    WAIT FOR period*4;

    -- part 1: 40 chips free running
    FOR i IN 1 TO 40 LOOP step('0'); END LOOP;

    -- part 2: seq_det in the middle of a bit, then 35 chips
    FOR i IN 1 TO 5 LOOP step('0'); END LOOP;
    step('1');
    -- expected: full_seq high right after seq_det
    FOR i IN 1 TO 35 LOOP step('0'); END LOOP;

    -- part 3: no PN code
    pn_sel <= "00";
    FOR i IN 1 TO 5 LOOP step('0'); END LOOP;
    step('1');                                  -- early in a bit: first chip
    -- expected: full_seq low (first chip of a new bit)
    FOR i IN 1 TO 35 LOOP step('0'); END LOOP;
    FOR i IN 1 TO 20 LOOP step('0'); END LOOP;
    step('1');                                  -- late in a bit: last chip
    -- expected: full_seq high (last chip, the old bit is finished)
    FOR i IN 1 TO 10 LOOP step('0'); END LOOP;

-- end testvector section
    end_of_sim <= true;
    WAIT;
    END PROCESS tb_gen;
END structural;
