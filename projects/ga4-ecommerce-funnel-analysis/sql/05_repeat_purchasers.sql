-- =====================================================================
-- 05_repeat_purchasers.sql
-- Repeat purchasing by device, January 2021 (GA4 public sample dataset)
-- Status: all results verified in BigQuery
-- =====================================================================
-- Question: Among devices that made a revenue purchase, how many bought again,
--           and how long did it take them to return?
--
-- Definitions
--   Device:    user_pseudo_id (a browser or device, not a person).
--   Purchase:  event 'purchase' with revenue > 0 (same as 04).
--   Order:     one row per device + transaction ID, earliest event kept (same rule as 04).
--   Gap:       minutes between a device's first and second order, divided by 1,440 (days).
--
-- Exclusions (burst or artifact activity)
--   8635951.7155332526    6 orders, 1 session, all within 28 minutes, shares txn 594908 with another user
--   12545442.9053678590  11 orders, 6 of 10 gaps under 5 minutes, 9 burst orders within 31 minutes, 3 sessions
--   2095299.8404862362   10 orders, 7 of 9 gaps under 5 minutes, 7 burst orders within 16 minutes, 2 sessions
--   Population after exclusion: 816 purchasing devices (819 - 3).
--
-- Verified results (January 2021)
--   Step 1.1  Same-session check, second orders within one hour (verified):
--             22 same-session | 0 different-session | 22 total
--             These are double-fired purchases in one visit, not returns.
--   Gap buckets, 39 devices with a second order (verified):
--             under 1 hour 22 | 1 hour to 1 day 5 | 1 to 7 days 6 | 7+ days 6
--             median 0.0083 days | p25 0.0028 | p75 3.03
--   Repeat rates, base 816 purchasing devices (verified):
--             any second order                39 (4.8%)  upper bound, includes same-visit double-fires
--             second order 1 hour or more     17 (2.1%)
--             second order 1 day or more      12 (1.5%)  HEADLINE
--   Step 1.2  Return timing, 12 devices with a second order at least one day later (verified):
--             median 8.34 days | p25 3.83 | p75 11.79
--
-- Caveats
--   One month of data: returns after late January are censored, so these rates are lower bounds.
--   The dedup rule in 04 (user + transaction ID) does not catch same-session double-fires,
--   because each duplicate carries a different transaction ID.
--   The 12-device return sample is too small for a reliable benchmark.
--
-- How to run: highlight from the top WITH down to the SELECT you want, then click Run.
--   Each final SELECT is a separate analysis. Only the first is active; the others are
--   commented out as reference and verified results.
-- =====================================================================

WITH purchase_events AS (
  SELECT
    user_pseudo_id,
    (SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS ga_session_id,
    TIMESTAMP_MICROS(event_timestamp) AS event_time,
    ecommerce.transaction_id AS txn,
    ecommerce.purchase_revenue_in_usd AS revenue,
    CONCAT(user_pseudo_id, '_', CAST((SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS STRING)) AS session_id
  FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`
  WHERE _TABLE_SUFFIX BETWEEN '20210101' AND '20210131'
    AND event_name = 'purchase'
    AND COALESCE(ecommerce.purchase_revenue_in_usd, 0) > 0
),

-- One row per device and transaction (same de-duplication rule as file 04)
device_orders AS (
  SELECT
    user_pseudo_id,
    txn,
    MIN(event_time) AS event_time,
    MIN(session_id) AS session_id,
    MAX(revenue) AS order_revenue
  FROM purchase_events
  GROUP BY user_pseudo_id, txn
),

-- One row per device: number of distinct orders
orders_per_device AS (
  SELECT user_pseudo_id, COUNT(*) AS orders
  FROM device_orders
  GROUP BY user_pseudo_id
),

-- Rank each device's orders by time
ranked_orders AS (
  SELECT
    user_pseudo_id,
    event_time,
    session_id,
    ROW_NUMBER() OVER (PARTITION BY user_pseudo_id ORDER BY event_time) AS order_seq
  FROM device_orders
),

-- First and second order per device (only devices with both)
first_two AS (
  SELECT
    user_pseudo_id,
    MIN(CASE WHEN order_seq = 1 THEN event_time END) AS first_order_time,
    MIN(CASE WHEN order_seq = 2 THEN event_time END) AS second_order_time,
    MIN(CASE WHEN order_seq = 1 THEN session_id END) AS first_session_id,
    MIN(CASE WHEN order_seq = 2 THEN session_id END) AS second_session_id
  FROM ranked_orders
  WHERE order_seq <= 2
  GROUP BY user_pseudo_id
  HAVING COUNT(*) = 2
),

-- Gap in days between first and second order, excluding the three devices
gaps AS (
  SELECT
    user_pseudo_id,
    TIMESTAMP_DIFF(second_order_time, first_order_time, MINUTE) / 1440.0 AS gap_days
  FROM first_two
  WHERE user_pseudo_id NOT IN (
    '8635951.7155332526',
    '12545442.9053678590',
    '2095299.8404862362'
  )
)

-- ---------------------------------------------------------------------
-- Step 1.1: same-session check on second orders within one hour (ACTIVE)
-- Verified: 22 same-session | 0 different-session | 22 total
-- ---------------------------------------------------------------------
SELECT
  COUNTIF(second_session_id = first_session_id) AS same_session,
  COUNTIF(second_session_id != first_session_id) AS different_session,
  COUNT(*) AS total_under_hour
FROM first_two
WHERE TIMESTAMP_DIFF(second_order_time, first_order_time, MINUTE) < 60
  AND user_pseudo_id NOT IN (
    '8635951.7155332526',
    '12545442.9053678590',
    '2095299.8404862362'
  );

-- ---------------------------------------------------------------------
-- Gap bucket counts and percentiles (39 devices)
-- Verified: 39 | 22 | 5 | 6 | 6 | median 0.0083 | p25 0.0028 | p75 3.03
-- ---------------------------------------------------------------------
-- SELECT
--   COUNT(*) OVER () AS devices,
--   COUNTIF(gap_days < 1/24) OVER () AS under_1_hour,
--   COUNTIF(gap_days >= 1/24 AND gap_days < 1) OVER () AS one_hour_to_one_day,
--   COUNTIF(gap_days >= 1 AND gap_days < 7) OVER () AS one_to_seven_days,
--   COUNTIF(gap_days >= 7) OVER () AS seven_days_plus,
--   PERCENTILE_CONT(gap_days, 0.5) OVER () AS median_gap_days,
--   PERCENTILE_CONT(gap_days, 0.25) OVER () AS p25_gap_days,
--   PERCENTILE_CONT(gap_days, 0.75) OVER () AS p75_gap_days
-- FROM gaps;

-- ---------------------------------------------------------------------
-- Repeat rates on the 816-device base
-- Verified: base 816 | repeat 39 | 1h+ 17 | 1 day+ 12
-- ---------------------------------------------------------------------
-- SELECT
--   (SELECT COUNT(*) FROM orders_per_device
--    WHERE user_pseudo_id NOT IN (
--      '8635951.7155332526', '12545442.9053678590', '2095299.8404862362')) AS base_devices,
--   COUNT(*) AS repeat_devices,
--   COUNTIF(gap_days >= 1/24) AS repeat_1h_plus,
--   COUNTIF(gap_days >= 1) AS repeat_1d_plus
-- FROM gaps;

-- ---------------------------------------------------------------------
-- Step 1.2: median gap for returns of one day or more
-- Verified: 12 devices | median 8.34 days | p25 3.83 | p75 11.79
-- ---------------------------------------------------------------------
-- SELECT DISTINCT
--   COUNT(*) OVER () AS devices,
--   PERCENTILE_CONT(gap_days, 0.5) OVER () AS median_gap_days,
--   PERCENTILE_CONT(gap_days, 0.25) OVER () AS p25_gap_days,
--   PERCENTILE_CONT(gap_days, 0.75) OVER () AS p75_gap_days
-- FROM gaps
-- WHERE gap_days >= 1;

-- ---------------------------------------------------------------------
-- Timing evidence for excluded devices (minutes between consecutive orders)
-- Verified: shows the burst pattern that justified the exclusions.
-- ---------------------------------------------------------------------
-- SELECT
--   user_pseudo_id,
--   txn,
--   event_time,
--   TIMESTAMP_DIFF(
--     event_time,
--     LAG(event_time) OVER (PARTITION BY user_pseudo_id ORDER BY event_time),
--     MINUTE
--   ) AS minutes_since_previous_order
-- FROM device_orders
-- WHERE user_pseudo_id IN ('12545442.9053678590', '2095299.8404862362')
-- ORDER BY user_pseudo_id, event_time;


