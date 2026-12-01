-- Goal: Break down the 4-step e-commerce funnel and conversion rates by traffic source (Jan 2021)
-- Note: traffic_source.source captures first-touch (user acquisition) traffic source

-- Step 1: Extract session IDs, event names, and first-touch traffic source
WITH session_events AS (
  SELECT
    event_name,
    CONCAT(
      user_pseudo_id,
      '_',
      CAST((SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS STRING)
    ) AS session_id,
    COALESCE(traffic_source.source, '(direct)') AS traffic_source
  FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`
  WHERE _TABLE_SUFFIX BETWEEN '20210101' AND '20210131'
),

-- Step 2: Count unique sessions at each funnel stage per traffic source
session_count AS (
  SELECT
    traffic_source,
    COUNT(DISTINCT session_id) AS total_sessions,
    COUNT(DISTINCT CASE WHEN event_name = 'view_item' THEN session_id END) AS view_item_sessions,
    COUNT(DISTINCT CASE WHEN event_name = 'add_to_cart' THEN session_id END) AS add_to_cart_sessions,
    COUNT(DISTINCT CASE WHEN event_name = 'begin_checkout' THEN session_id END) AS begin_checkout_sessions,
    COUNT(DISTINCT CASE WHEN event_name = 'purchase' THEN session_id END) AS purchase_sessions
  FROM session_events
  GROUP BY traffic_source
)

-- Step 3: Calculate step-to-step conversion rates ordered by traffic volume
SELECT
  traffic_source,
  total_sessions,
  view_item_sessions,
  add_to_cart_sessions,
  begin_checkout_sessions,
  purchase_sessions,
  SAFE_DIVIDE(add_to_cart_sessions, view_item_sessions) * 100 AS add_to_cart_rate,
  SAFE_DIVIDE(begin_checkout_sessions, add_to_cart_sessions) * 100 AS begin_checkout_rate,
  SAFE_DIVIDE(purchase_sessions, begin_checkout_sessions) * 100 AS purchase_rate
FROM session_count
ORDER BY total_sessions DESC;
