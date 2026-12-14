-----------------------
--| Simon Huijsman	|--
--| 13/12/2026		|--
-----------------------
--#  CLOCK DIVIDER  #--
--#  FOR RECEIVER   #--
-----------------------

-- Library
LIBRARY ieee;
USE ieee.std_logic_1164.ALL;
USE ieee.std_logic_unsigned.ALL;

-- The clock divider is used to slow down the receiver. The FPGA is too fast (100MHz) for the antenna's, so 
-- if we don't slow down the FPGA boards, we'll miss on necessary data.
-- It takes the top file of the receiver (Receive.vhd) as a component and adds a simple 10-bit clock (16 times
-- slower than the transmitter). The overflow of the counter activates the enable clock (EC) in the receiver.
-- * main file: Receive.vhd

-- In en uitgangen
ENTITY Receive_clkDiv IS
GENERIC (N:     natural := 10);
	PORT(clk:		    IN  std_logic;
         EC:            IN  std_logic;
	     rst_b:         IN  std_logic;
		 sdi_spread:    IN  std_logic;
	     pn_sel:        IN  std_logic_vector(1 DOWNTO 0);
		 seg_out:       OUT std_logic_vector(7 DOWNTO 0));
	     --an_out:        OUT std_logic_vector(7 DOWNTO 0));
    END;

ARCHITECTURE behaviour OF Receive_clkDiv IS
-- Import Receiver top file
COMPONENT Receiver
	PORT(clk:		    IN  std_logic;
         EC:            IN  std_logic;
	     rst_b:         IN  std_logic;
		 sdi_spread:    IN  std_logic;
	     pn_sel:        IN  std_logic_vector(1 DOWNTO 0);
		 seg_out:       OUT std_logic_vector(7 DOWNTO 0);
	     an_out:        OUT std_logic_vector(7 DOWNTO 0));
END COMPONENT;

FOR Rec_data: Receiver USE ENTITY work.Receiver(behaviour);

-- Constants en signals declaration
CONSTANT zero:              std_logic_vector((N-1) DOWNTO 0) := (OTHERS => '0');

SIGNAL p_count, n_count:    std_logic_vector((N-1) DOWNTO 0) := zero;
SIGNAL div_clk:             std_logic := '0';

BEGIN
Rec_data: Receiver
    PORT MAP(
        clk         => clk,
        EC          => div_clk,
        rst_b       => rst_b,
        sdi_spread  => sdi_spread,
        pn_sel      => pn_sel,
        seg_out     => seg_out,
        an_out      => OPEN
    );

-- Two process method (sequential and combinational)
    -- Process 1: sequential logic
    seq: PROCESS(clk)
    BEGIN
        IF rising_edge(clk) THEN
            IF rst_b = '0' THEN p_count <= zero;
            ELSE                p_count <= n_count;
            END IF;
        END IF;
    END PROCESS seq;

    -- Process 2: combinational logic
    comb: PROCESS(p_count)
    BEGIN
        n_count <= p_count + 1;
        IF p_count = zero THEN  div_clk <= '1';
        ELSE                    div_clk <= '0';
        END IF;
    END PROCESS comb;
END;
