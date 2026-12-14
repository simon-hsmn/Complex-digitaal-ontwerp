-----------------------
--| Simon Huijsman	|--
--| 11/12/2026		|--
-----------------------
--#   DATA LATCH    #--
-----------------------

-- Library
LIBRARY ieee;
USE ieee.std_logic_1164.ALL;
USE ieee.std_logic_unsigned.ALL;

-- The data latch checks the 11 received bits of the data link layer. Only when bits 10..4 are equal to the
-- preamble (0111110), a complete frame has been received and the 4 data bits can be taken. To be sure that no
-- wrong value is shown (e.g. a frame with bit errors during the synchronisation), the new data is only stored
-- in the latch when two frames after each other contain the same data. The value stays on the display until
-- the next valid data, so wrong or incomplete frames are never shown.
-- The preamble contains five ones in a row, which can never appear inside 4 data bits, so the preamble is only
-- found at the correct position.
-- When the antenna modules invert the signal, all received bits are inverted (the matched filter finds the
-- inverted PN code as well). The inverted preamble (1000001) is also unique, so in that case the inverted data
-- is taken: the receiver works with both polarities of the antenna signal.
-- @Param rst_b:      input signal of type std_logic; resets the latch to 0 when low
-- @Param data_in:    input signal of type std_logic_vector(10 DOWNTO 0); the last 11 received bits
-- @Output data_out:  output signal of type std_logic_vector(3 DOWNTO 0); the last correctly received data

-- In en uitgangen
ENTITY data_latch IS
PORT(
	clk:        IN  std_logic;
    EC:         IN  std_logic;
    rst_b:      IN  std_logic;
    data_in:    IN  std_logic_vector(10 DOWNTO 0);
	data_out:	OUT std_logic_vector(3 DOWNTO 0)
	);
END;

ARCHITECTURE behaviour OF data_latch IS
-- Constants en signals declaration
CONSTANT preamble:          std_logic_vector(6 DOWNTO 0) := "0111110";
SIGNAL p_data, n_data:      std_logic_vector(3 DOWNTO 0) := (OTHERS => '0');   -- latch (shown on the display)
SIGNAL p_last, n_last:      std_logic_vector(3 DOWNTO 0) := (OTHERS => '0');   -- data of the last frame
SIGNAL p_found:             std_logic := '0';                                   -- frame found in the last period
SIGNAL found:               std_logic;                                          -- frame found now
SIGNAL frame_data:          std_logic_vector(3 DOWNTO 0);                       -- data of the frame found now

BEGIN
-- Two process method (sequential and combinational)
    -- Process 1: sequential logic
    seq: PROCESS(clk)
    BEGIN
        IF rising_edge(clk) AND EC = '1' THEN
            IF rst_b = '0' THEN
                p_data <= (OTHERS => '0');
                p_last <= (OTHERS => '0');
                p_found <= '0';
            ELSE
                p_data <= n_data;
                p_last <= n_last;
                p_found <= found;
            END IF;
        END IF;
    END PROCESS seq;

    -- Process 2: combinational logic
    comb: PROCESS(data_in, p_data, p_last, p_found, found, frame_data)
    BEGIN
        -- search the preamble (or the inverted preamble)
        IF data_in(10 DOWNTO 4) = preamble THEN            -- complete frame
            found <= '1';
            frame_data <= data_in(3 DOWNTO 0);
        ELSIF data_in(10 DOWNTO 4) = NOT preamble THEN     -- complete inverted frame
            found <= '1';
            frame_data <= NOT data_in(3 DOWNTO 0);
        ELSE
            found <= '0';
            frame_data <= data_in(3 DOWNTO 0);
        END IF;

        -- default: keep the old values
        n_data <= p_data;
        n_last <= p_last;
        IF found = '1' AND p_found = '0' THEN               -- a new frame (the frame stays one bit long)
            n_last <= frame_data;
            IF frame_data = p_last THEN                     -- same data as the last frame: show it
                n_data <= frame_data;
            END IF;
        END IF;
    END PROCESS comb;

    data_out <= p_data;
END;
