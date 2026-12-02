-- Goal: Show unique sessions at each funnel step, with step-to-step and cumulative rates (Jan 2021)
-- Session definition: user_pseudo_id + ga_session_id (0 of 1,210,147 events lacked a session ID; see 01 file)
-- Previous result (original query): 23,105 view_item -> 4,537 add_to_cart (19.64%)
--   -> 2,159 begin_checkout (47.59%) -> 1,115 purchase (51.64%)
-- Purchase definition: a session counts as purchased if it has at least one 'purchase' event.
--   purchase_sessions_with_revenue is a sensitivity check that also requires revenue > 0.
--   Purchase events with NULL/$0 revenue are examined separately in 04_purchase_revenue_audit.sql.
-- Limitation: steps are counted independently, so the funnel is not strictly sequential.
--   The two integrity columns at the end show how many sessions skip a step.

-- Step 1: One row per EVENT, with user ID, session ID, event name, and purchase revenue
WITH session_events AS (
  SELECT
    user_pseudo_id,
    (SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS ga_session_id,
    event_name,
    ecommerce.purchase_revenue_in_usd AS revenue
  FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`
  WHERE _TABLE_SUFFIX BETWEEN '20210101' AND '20210131'
),

-- Step 2: Collapse to one row per SESSION, flagging which funnel steps it reached
sessions AS (
  SELECT
    user_pseudo_id,
    ga_session_id,
    LOGICAL_OR(event_name = 'view_item') AS viewed_item,
    LOGICAL_OR(event_name = 'add_to_cart') AS added_to_cart,
    LOGICAL_OR(event_name = 'begin_checkout') AS began_checkout,
    LOGICAL_OR(event_name = 'purchase') AS purchased,
    LOGICAL_OR(event_name = 'purchase' AND COALESCE(revenue, 0) > 0) AS purchased_with_revenue
  FROM session_events
  WHERE ga_session_id IS NOT NULL
  GROUP BY user_pseudo_id, ga_session_id
)

-- Step 3: Count sessions per step, then calculate rates and integrity checks
SELECT
  COUNT(*) AS total_sessions,
  COUNTIF(viewed_item) AS view_item_sessions,
  COUNTIF(added_to_cart) AS add_to_cart_sessions,
  COUNTIF(began_checkout) AS begin_checkout_sessions,
  COUNTIF(purchased) AS purchase_sessions,
  COUNTIF(purchased_with_revenue) AS purchase_sessions_with_revenue,

  -- Step-to-step rates (each step divided by the previous step)
  ROUND(SAFE_DIVIDE(COUNTIF(added_to_cart), COUNTIF(viewed_item)) * 100, 2) AS add_to_cart_rate,
  ROUND(SAFE_DIVIDE(COUNTIF(began_checkout), COUNTIF(added_to_cart)) * 100, 2) AS begin_checkout_rate,
  ROUND(SAFE_DIVIDE(COUNTIF(purchased), COUNTIF(began_checkout)) * 100, 2) AS purchase_rate,

  -- Cumulative rates (each step divided by ALL sessions)
  ROUND(SAFE_DIVIDE(COUNTIF(viewed_item), COUNT(*)) * 100, 2) AS pct_sessions_viewing_item,
  ROUND(SAFE_DIVIDE(COUNTIF(purchased), COUNT(*)) * 100, 2) AS overall_conversion_pct,

  -- Funnel integrity checks
  COUNTIF(purchased AND NOT began_checkout) AS purchases_without_checkout,
  COUNTIF(added_to_cart AND NOT viewed_item) AS carts_without_view
FROM sessions;
