WITH long_side_trades AS (
  -- keep only LONG-side trades and explode the nested PartyID information
  SELECT
    t.LastPx,
    t.StrikePrice,
    LOWER(party.PartyID) AS party_id
  FROM `bigquery-public-data.cymbal_investments.trade_capture_report` t
  CROSS JOIN UNNEST(t.Sides) AS side
  CROSS JOIN UNNEST(side.PartyIDs) AS party
  WHERE side.Side = 'LONG'                     -- only long-side trades
),
classified_trades AS (
  -- tag each trade with its strategy and compute intrinsic value
  SELECT
    CASE
      WHEN party_id LIKE '%luck%'  THEN 'feeling-lucky'
      WHEN party_id LIKE '%momo%'  THEN 'momentum'
      ELSE NULL
    END AS strategy,
    GREATEST(LastPx - StrikePrice, 0) AS intrinsic_value
  FROM long_side_trades
),
strategy_avgs AS (
  -- average intrinsic value for each strategy of interest
  SELECT
    strategy,
    AVG(intrinsic_value) AS avg_intrinsic_value
  FROM classified_trades
  WHERE strategy IN ('feeling-lucky', 'momentum')
  GROUP BY strategy
)
-- difference between the two strategies’ average intrinsic value
SELECT
  COALESCE(
    (SELECT avg_intrinsic_value FROM strategy_avgs WHERE strategy = 'feeling-lucky'),0
  )
  -
  COALESCE(
    (SELECT avg_intrinsic_value FROM strategy_avgs WHERE strategy = 'momentum'),0
  ) AS avg_intrinsic_value_difference;