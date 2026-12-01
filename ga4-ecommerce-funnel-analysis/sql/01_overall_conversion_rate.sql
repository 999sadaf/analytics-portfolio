-- Goal: Calculate total sessions, sessions with a purchase, and overall conversion rate (Jan 2021)
-- Result: 118,380 total sessions | 1,115 purchase sessions | 0.94% conversion rate

-- Step 1: Extract unique session IDs and event names for January 2021
WITH session_events AS (
  SELECT
    event_name,
    CONCAT(
      user_pseudo_id,
      '_',
      CAST((SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS STRING)
    ) AS session_id
  FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`
  WHERE _TABLE_SUFFIX BETWEEN '20210101' AND '20210131'
),

-- Step 2: Count total unique sessions and sessions with at least one purchase
session_count AS (
  SELECT
    COUNT(DISTINCT session_id) AS total_sessions,
    COUNT(DISTINCT CASE WHEN event_name = 'purchase' THEN session_id END) AS total_purchases
  FROM session_events
)

-- Step 3: Calculate overall session conversion rate
SELECT
  total_sessions,
  total_purchases,
  SAFE_DIVIDE(total_purchases, total_sessions) * 100 AS conversion_rate
FROM session_count;
