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

-- The DPLL (Digital Phase-Locked Loop) synchronises the receiver with the chips of the transmitter (tracking).
-- The receiver runs 16 times faster than the chip rate, so one chip lasts 16 clock enable periods. A numerically
-- controlled oscillator (NCO) generates a chip_sample pulse every 16 periods. The transition segment decoder
-- measures where a transition (extb) of sdi_spread falls in that period and the NCO period is corrected so that
-- chip_sample moves to the middle of the chip:
--   segment A (0..4)   -> transition just after the sample: sample too late  -> next period 3 shorter (13)
--   segment B (5,6)    -> sample a bit too late                              -> next period 1 shorter (15)
--   segment C (7,8)    -> sample in the middle of the chip, or no transition -> nominal period (16)
--   segment D (9,10)   -> sample a bit too early                             -> next period 1 longer  (17)
--   segment E (11..15) -> transition just before the sample: sample too early -> next period 3 longer (19)
-- @Param rst_b:         input signal of type std_logic to reset the DPLL when low (active low)
-- @Param sdi_spread:    input signal of type std_logic; the received chips (synchronised to clk)
-- @Output extb_out:     output signal of type std_logic; high during one period when sdi_spread changes
-- @Output chip_sample:  output signal of type std_logic; sample pulse in the middle of every chip
-- @Output chip_sample1: output signal of type std_logic; chip_sample delayed by one clock enable period
-- @Output chip_sample2: output signal of type std_logic; chip_sample delayed by two clock enable periods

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
CONSTANT nco_nom:           std_logic_vector(4 DOWNTO 0) := "01111";    -- 15: nominal period of 16
SIGNAL sdi_reg1, sdi_reg2:  std_logic := '0';
SIGNAL extb:                std_logic;
SIGNAL seg_cnt:             std_logic_vector(3 DOWNTO 0) := (OTHERS => '0');
SIGNAL nco_cnt:             std_logic_vector(4 DOWNTO 0) := nco_nom;
SIGNAL preload:             std_logic_vector(4 DOWNTO 0);   -- 5 bits because we need to count up to 18 (15 + 3)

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
    seg_count: PROCESS(clk)
    BEGIN
        IF rising_edge(clk) AND EC = '1' THEN
            IF rst_b = '0' THEN
                seg_cnt <= (OTHERS => '0');
            ELSIF chip_sample_i = '1' THEN
                -- Align phase counter to the generated chip_sample
                seg_cnt <= (OTHERS => '0');
            ELSIF seg_cnt /= "1111" THEN
                -- Stop at 15 when the period is made longer (segment E stays segment E)
                seg_cnt <= seg_cnt + 1;
            END IF;
        END IF;
    END PROCESS seg_count;

    -- Decode segments when a transition (extb) occurs
    seg_decode: PROCESS(extb, seg_cnt)
    BEGIN
        seg_a <= '0';
        seg_b <= '0';
        seg_c <= '0';
        seg_d <= '0';
        seg_e <= '0';
        IF extb = '1' THEN
            CASE seg_cnt IS
                WHEN "0000" | "0001" | "0010" | "0011" | "0100" =>  seg_a <= '1';
                WHEN "0101" | "0110" =>                             seg_b <= '1';
                WHEN "0111" | "1000" =>                             seg_c <= '1';
                WHEN "1001" | "1010" =>                             seg_d <= '1';
                WHEN OTHERS =>                                      seg_e <= '1';
            END CASE;
        END IF;
    END PROCESS seg_decode;

-- =========================================================================
-- 3. Segment Semaphore (remembers the detected segment until the next chip_sample)
-- =========================================================================
    semaphore: PROCESS(clk)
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
    END PROCESS semaphore;

-- =========================================================================
-- 4. Numerically Controlled Oscillator (NCO) & Delay Chain
-- =========================================================================
    -- The NCO is a down-counter: period = preload + 1
    --   segment A        -> -3  (preload = 12)
    --   segment B        -> -1  (preload = 14)
    --   segment C / none ->  0  (preload = 15)
    --   segment D        -> +1  (preload = 16)
    --   segment E        -> +3  (preload = 18)
    nco_preload: PROCESS(sema_a, sema_b, sema_c, sema_d, sema_e)
    BEGIN
        IF sema_a = '1' THEN
            preload <= "01100"; -- 12
        ELSIF sema_b = '1' THEN
            preload <= "01110"; -- 14
        ELSIF sema_c = '1' THEN
            preload <= "01111"; -- 15
        ELSIF sema_d = '1' THEN
            preload <= "10000"; -- 16
        ELSIF sema_e = '1' THEN
            preload <= "10010"; -- 18
        ELSE
            preload <= nco_nom; -- Default 15 (no extb)
        END IF;
    END PROCESS nco_preload;

    -- NCO down-counter
    nco: PROCESS(clk)
    BEGIN
        IF rising_edge(clk) AND EC = '1' THEN
            IF rst_b = '0' THEN
                nco_cnt <= nco_nom;
            ELSIF nco_cnt = "00000" THEN
                nco_cnt <= preload;
            ELSE
                nco_cnt <= nco_cnt - 1;
            END IF;
        END IF;
    END PROCESS nco;

    -- chip_sample fires when NCO reaches 0
    chip_sample_i <= '1' WHEN nco_cnt = "00000" ELSE '0';

    -- Two D-flip-flops for delayed sample strobes (chip_sample1, chip_sample2)
    delay_chain: PROCESS(clk)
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
    END PROCESS delay_chain;

    -- Output assignments
    chip_sample  <= chip_sample_i;
    chip_sample1 <= chip_sample1_i;
    chip_sample2 <= chip_sample2_i;
    extb_out     <= extb;
END;
