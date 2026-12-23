-- 04_revenue_sanity_check.sql
-- Purpose: check purchase revenue data before reporting revenue or revenue-based conversion. January 2021.
--
-- Summary of findings
--   Purchase events (any):                      1,204
--   Purchase events with revenue > 0:             904  (in 845 sessions)
--   Purchase events with NULL or $0 revenue:      300  (295 in 270 no-revenue sessions; 5 inside revenue sessions)
--   Distinct order IDs among revenue events:      894  (884 single, 9 same-session duplicates, 1 shared ID across users)
--   Same-session duplicates removed:              9 events, $470 (0.82% of revenue)
--   Revenue before / after dedup:                 $57,350 / $56,880
--   Revenue per session (118,380 sessions):       $0.48 either way
--   Shared transaction ID across two users:       594908, both events kept (different users, dates, and amounts)
--   Sessions with more than one order:            26 of 845 (76 orders; 819 + 76 = 895)
--   Revenue purchases with no recorded source:    0 (every (direct) session is GA4's own label)
--
-- Each query is a complete statement with its own WITH block. Run one at a time by highlighting it, then Run.

-- ============================================================
-- Query 1: Headline counts for revenue purchase events
-- Expected: 904 events | 894 distinct order IDs | 0 missing or '(not set)' IDs
-- ============================================================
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
)
SELECT
  COUNT(*) AS revenue_events,
  COUNT(DISTINCT txn) AS distinct_order_ids,
  COUNTIF(txn IS NULL OR txn = '(not set)') AS missing_or_notset_txn
FROM purchase_events;


-- ============================================================
-- Query 2: Classify each order by how often its ID repeats
-- Expected: single 884 orders | same session 9 orders (18 events) | across users 1 order (2 events, revenue differs)
-- Note: 'repeat across sessions' means the same transaction ID appears in different user + session pairs.
-- For order 594908 the two sessions belong to different users, so this is a shared ID, not a repeat.
-- ============================================================
/* First attempt (kept for reference, not runnable): counted distinct transaction IDs within a group of one order.
   COUNT(DISTINCT txn) is always 1 inside a per-order group, so this could not show repeats.
SELECT
  COUNT(DISTINCT txn) AS order_id, COUNT(*) AS total_events, COUNT(DISTINCT(CONCAT(user_pseudo_id, ga_session_id))) AS distinct_session
FROM purchase_events
WHERE txn IS NOT NULL OR txn = '(not set)'
GROUP BY txn
HAVING distinct_session > 1
ORDER BY distinct_session DESC;
*/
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
orders_summary AS (
  SELECT
    txn,
    COUNT(*) AS total_events,
    COUNT(DISTINCT session_id) AS distinct_session,
    MIN(revenue) = MAX(revenue) AS is_equal,
    CASE
      WHEN COUNT(*) = 1 THEN 'single'
      WHEN COUNT(*) > 1 AND COUNT(DISTINCT session_id) = 1 THEN 'repeat in the same session'
      WHEN COUNT(*) > 1 AND COUNT(DISTINCT session_id) > 1 THEN 'repeat across sessions'
    END AS order_type
  FROM purchase_events
  WHERE txn IS NOT NULL AND txn != '(not set)'
  GROUP BY txn
)
SELECT
  order_type,
  COUNT(*) AS total_orders,
  SUM(total_events) AS total_events,
  SUM(distinct_session) AS total_sessions,
  COUNTIF(is_equal) AS orders_with_matching_revenue
FROM orders_summary
GROUP BY order_type
ORDER BY total_orders DESC;


-- ============================================================
-- Query 3: Inspect the order ID that appears under more than one user
-- Result: txn 594908 | user A, 20 Jan 2021, $113 | user B, 24 Jan 2021, $74
-- Conclusion: two customers, not a repeat. Both kept.
-- ============================================================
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
cross_session_order AS (
  SELECT txn
  FROM purchase_events
  WHERE txn IS NOT NULL AND txn != '(not set)'
  GROUP BY txn
  HAVING COUNT(DISTINCT session_id) > 1
)
SELECT *
FROM purchase_events
WHERE txn IN (SELECT txn FROM cross_session_order)
ORDER BY event_time;


-- ============================================================
-- Query 4: Revenue effect of de-duplication
-- Rule: keep the earliest event per user + transaction ID.
-- Expected: 904 events | 895 kept | 9 removed | $57,350 raw | $56,880 deduplicated
-- ============================================================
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
ranked_events AS (
  SELECT
    txn,
    event_time,
    revenue,
    ROW_NUMBER() OVER (PARTITION BY user_pseudo_id, txn ORDER BY event_time) AS row_num
  FROM purchase_events
)
SELECT
  COUNT(*) AS total_events_before_dedup,
  COUNTIF(row_num = 1) AS kept_rows,
  COUNTIF(row_num > 1) AS removed_duplicate_rows,
  SUM(revenue) AS raw_revenue_usd,
  SUM(CASE WHEN row_num = 1 THEN revenue END) AS deduplicated_revenue_usd
FROM ranked_events;


-- ============================================================
-- Query 5: How many purchase sessions contained more than one order?
-- Result: 845 purchase sessions | 895 orders | 26 sessions (3.1%) with more than one order
-- Check: 819 single-order sessions + 76 orders in multi-order sessions = 895
-- ============================================================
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
per_session AS (
  SELECT session_id, COUNT(DISTINCT txn) AS orders_in_session
  FROM purchase_events
  GROUP BY session_id
)
SELECT
  COUNT(DISTINCT session_id) AS total_session,
  SUM(orders_in_session) AS total_orders,
  COUNTIF(orders_in_session > 1) AS session_with_more_than_one_order
FROM per_session;


-- ============================================================
-- Query 6: How many (direct) sessions had no recorded source at all?
-- Result: 0. GA4 records direct visits with its own '(direct)' label, so COALESCE changed no rows.
-- ============================================================
WITH raw_events AS (
  SELECT
    CONCAT(
      user_pseudo_id,
      '_',
      CAST((SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS STRING)
    ) AS session_id,
    traffic_source.source AS raw_source
  FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`
  WHERE _TABLE_SUFFIX BETWEEN '20210101' AND '20210131'
)
SELECT COUNT(DISTINCT session_id) AS sessions_no_source
FROM raw_events
WHERE raw_source IS NULL;

