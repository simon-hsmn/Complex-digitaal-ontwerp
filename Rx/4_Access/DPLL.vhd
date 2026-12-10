-----------------------
--| Simon Huijsman	|--
--| 06/12/2026		|--
-----------------------
--#      DPLL    	#--
--# (Digital Phase- #--
--#   Locked Loop)	#--
-----------------------

-- Library
LIBRARY ieee;
USE ieee.std_logic_1164.ALL;
USE ieee.std_logic_unsigned.ALL;

-- The DPLL (Digital Phase-Locked Loop) detects a transition and can make changes to the the synchronization
-- of the receiver. It is used to synchronize the receiver with the transmitter by adjusting the phase of the
-- local clock based on the received signal.
-- @Param rst_b:         input signal of type std_logic to reset the DPLL when low (active low)
-- @Param sdi_spread:    input signal of type std_logic; the serial data input (1-bit data stream)
-- @Output chip_sample:  output signal of type std_logic; the sampled chip value
-- @Output chip_sample1: output signal of type std_logic; the sampled chip value delayed by one clock cycle
-- @Output chip_sample2: output signal of type std_logic; the sampled chip value delayed by two clock cycles

-- In en uitgangen
ENTITY dpll IS
PORT(
	clk:            IN  std_logic;
    EC:             IN  std_logic;
    rst_b:          IN  std_logic;
    sdi_spread:     IN  std_logic;
    extb_out:       OUT std_logic;
    chip_sample:    OUT std_logic;
    chip_sample1:   OUT std_logic;
    chip_sample2:   OUT std_logic
	);
END;

ARCHITECTURE behaviour OF dpll IS
-- Constants en signals declaration
SIGNAL sdi_reg1, sdi_reg2:  std_logic := '0';
SIGNAL extb:                std_logic;
SIGNAL seg_cnt:             std_logic_vector(3 downto 0) := (others => '0');
SIGNAL nco_cnt:             std_logic_vector(4 downto 0) := "01111"; -- 15
SIGNAL preload:             std_logic_vector(4 downto 0);   -- 5 bits because we need to count up to 18 (15 + 3)

SIGNAL seg_a, seg_b, seg_c, seg_d, seg_e:       std_logic;
SIGNAL sema_a, sema_b, sema_c, sema_d, sema_e:  std_logic := '0';

SIGNAL chip_sample_i:       std_logic;
SIGNAL chip_sample1_i:      std_logic := '0';
SIGNAL chip_sample2_i:      std_logic := '0';

BEGIN

-- =========================================================================
-- 1. Transition Detector (extb = rising or falling edge on sdi_spread)
-- =========================================================================
    trans_detect: PROCESS(clk)
    BEGIN
        IF rising_edge(clk) AND EC = '1' THEN
            IF rst_b = '0' THEN
                sdi_reg1 <= '0';
                sdi_reg2 <= '0';
            ELSE
                sdi_reg1 <= sdi_spread;
                sdi_reg2 <= sdi_reg1;
            END IF;
        END IF;
    END PROCESS trans_detect;

    extb <= sdi_reg1 XOR sdi_reg2;

-- =========================================================================
-- 2. Transition Segment Decoder (0..15 chip phase reference counter)
-- =========================================================================
    seg_decode: PROCESS(clk)
    BEGIN
        IF rising_edge(clk) AND EC = '1' THEN
            IF rst_b = '0' THEN
                seg_cnt <= (OTHERS => '0');
            ELSIF chip_sample_i = '1' THEN
                -- Align phase counter to the generated chip_sample
                seg_cnt <= (OTHERS => '0');
            ELSE
                seg_cnt <= seg_cnt + 1;
            END IF;
        END IF;
    END PROCESS seg_decode;

    -- Decode segments when a transition (extb) occurs
    seg_a <= '1' WHEN (extb = '1' AND seg_cnt <= "0100") ELSE '0';
    seg_b <= '1' WHEN (extb = '1' AND (seg_cnt = "0101" OR seg_cnt = "0110")) ELSE '0';
    seg_c <= '1' WHEN (extb = '1' AND (seg_cnt = "0111" OR seg_cnt = "1000")) ELSE '0';
    seg_d <= '1' WHEN (extb = '1' AND (seg_cnt = "1001" OR seg_cnt = "1010")) ELSE '0';
    seg_e <= '1' WHEN (extb = '1' AND seg_cnt >= "1011") ELSE '0';

-- =========================================================================
-- 3. Segment Semaphore (latches detected segment until next NCO reload)
-- =========================================================================
    PROCESS(clk)
    BEGIN
        IF rising_edge(clk) AND EC = '1' THEN
            IF rst_b = '0' OR chip_sample_i = '1' THEN
                sema_a <= '0';
                sema_b <= '0';
                sema_c <= '0';
                sema_d <= '0';
                sema_e <= '0';
            ELSE
                IF seg_a = '1' THEN sema_a <= '1'; END IF;
                IF seg_b = '1' THEN sema_b <= '1'; END IF;
                IF seg_c = '1' THEN sema_c <= '1'; END IF;
                IF seg_d = '1' THEN sema_d <= '1'; END IF;
                IF seg_e = '1' THEN sema_e <= '1'; END IF;
            END IF;
        END IF;
    END PROCESS;

-- =========================================================================
-- 4. Numerically Controlled Oscillator (NCO) & Delay Chain
-- =========================================================================
    -- Nominal period = 16 cycles -> reload value = 15 (counts 15 down to 0)
    -- Adjustments from slide 13:
    --   segmentA (early) -> +3  (preload = 18)
    --   segmentB         -> +1  (preload = 16)
    --   segmentC / none  ->  0  (preload = 15)
    --   segmentD         -> -1  (preload = 14)
    --   segmentE (late)  -> -3  (preload = 12)
    PROCESS(sema_a, sema_b, sema_c, sema_d, sema_e)
    BEGIN
        IF sema_a = '1' THEN
            preload <= "10010"; -- 18
        ELSIF sema_b = '1' THEN
            preload <= "10000"; -- 16
        ELSIF sema_c = '1' THEN
            preload <= "01111"; -- 15
        ELSIF sema_d = '1' THEN
            preload <= "01110"; -- 14
        ELSIF sema_e = '1' THEN
            preload <= "01100"; -- 12
        ELSE
            preload <= "01111"; -- Default 15 (no extb)
        END IF;
    END PROCESS;

    -- NCO down-counter
    PROCESS(clk)
    BEGIN
        IF rising_edge(clk) AND EC = '1' THEN
            IF rst_b = '0' THEN
                nco_cnt <= "01111"; -- 15
            ELSIF nco_cnt = "00000" THEN
                nco_cnt <= preload;
            ELSE
                nco_cnt <= nco_cnt - 1;
            END IF;
        END IF;
    END PROCESS;

    -- chip_sample fires when NCO reaches 0
    chip_sample_i <= '1' WHEN nco_cnt = "00000" ELSE '0';

    -- Two D-flip-flops for delayed sample strobes (chip_sample1, chip_sample2)
    PROCESS(clk)
    BEGIN
        IF rising_edge(clk) AND EC = '1' THEN
            IF rst_b = '0' THEN
                chip_sample1_i <= '0';
                chip_sample2_i <= '0';
            ELSE
                chip_sample1_i <= chip_sample_i;
                chip_sample2_i <= chip_sample1_i;
            END IF;
        END IF;
    END PROCESS;

    -- Output assignments
    chip_sample  <= chip_sample_i;
    chip_sample1 <= chip_sample1_i;
    chip_sample2 <= chip_sample2_i;
    extb_out     <= extb;
END;
