-- Goal: 4-step funnel and step-to-step rates by first-touch traffic source (Jan 2021)
-- Question: do users first acquired through each source convert differently?
-- traffic_source.source is FIRST-TOUCH (how the user was first acquired), not how this session arrived.
-- Session definition: user_pseudo_id + ga_session_id (see 01).
-- Purchase definition: any 'purchase' event, same as 02's purchase_sessions. Rates here are NOT yet
--   revised for the revenue-based definition (planned follow-up; see 02 and 04).
-- Volume filter: only sources with at least 1,000 sessions are shown. Rates for smaller sources are unstable.
-- Known issues: placeholder values such as (direct) and (data deleted) appear. Review them before comparing.
-- Reconciliation: without the volume filter, sources should sum to 118,380 sessions and 1,115 purchase sessions.
--   If they don't, some session has events with different source values, and that needs checking.

-- Step 1: One row per EVENT, with session ID, event name, and first-touch source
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

-- Step 3: Step-to-step rates, filtered to sources with enough volume, ordered by volume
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
WHERE total_sessions >= 1000  -- volume filter runs after grouping, so it sits in the outer query
ORDER BY total_sessions DESC;
