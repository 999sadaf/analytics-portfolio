-- Goal: Calculate total sessions, sessions with a purchase, and overall conversion rate (Jan 2021)
-- Result: 118,380 total sessions | 1,115 purchase sessions (any purchase event) | 0.94% conversion rate
-- Revenue-based comparison: 845 purchase sessions with revenue > 0 | 0.71% (see 02 and 04)
-- Validation: matches an independent count using CONCAT(user_pseudo_id, '_', ga_session_id) with COUNT(DISTINCT).
--             0 of 1,210,147 events lacked a ga_session_id (see Query 2).
-- Session definition: user_pseudo_id + ga_session_id (ga_session_id is a timestamp, so it is not unique on its own)
-- Purchase definition: any event named 'purchase'. The stricter definition (revenue > 0) is in 04.

-- Query 1: Overall session conversion rate

-- Step 1: One row per EVENT with user ID, session ID, and event name
WITH session_events AS (
  SELECT
    user_pseudo_id,
    (SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS ga_session_id,
    event_name
  FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`
  WHERE _TABLE_SUFFIX BETWEEN '20210101' AND '20210131'
),

-- Step 2: One row per SESSION, flagging whether it included a purchase event
sessions AS (
  SELECT
    user_pseudo_id,
    ga_session_id,
    LOGICAL_OR(event_name = 'purchase') AS has_purchase
  FROM session_events
  WHERE ga_session_id IS NOT NULL
  GROUP BY user_pseudo_id, ga_session_id
)

-- Step 3: Count sessions and calculate the conversion rate
SELECT
  COUNT(*) AS total_sessions,
  COUNTIF(has_purchase) AS purchase_sessions,
  ROUND(SAFE_DIVIDE(COUNTIF(has_purchase), COUNT(*)) * 100, 2) AS conversion_rate_pct
FROM sessions;


-- Query 2: Data quality check, events missing a session ID
-- Result: 0 events missing a session ID out of 1,210,147 total events
WITH session_events AS (
  SELECT
    user_pseudo_id,
    (SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS ga_session_id,
    event_name
  FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`
  WHERE _TABLE_SUFFIX BETWEEN '20210101' AND '20210131'
)
SELECT
  COUNTIF(ga_session_id IS NULL) AS events_missing_session_id,
  COUNT(*) AS total_events
FROM session_events;
