WITH long_trades AS (
  -- focus on long-side trades and calculate intrinsic value
  SELECT
    LastPx - StrikePrice AS intrinsic_value,
    LOWER(party.PartyID)                            AS party_id
  FROM
    `bigquery-public-data.cymbal_investments.trade_capture_report`,
    UNNEST(Sides)  AS side,            -- explode Sides array
    UNNEST(side.PartyIDs) AS party     -- explode PartyIDs array
  WHERE
    side.Side = 'LONG'                 -- only LONG-side trades
),
classified AS (
  -- label each trade by strategy inferred from the PartyID
  SELECT
    intrinsic_value,
    CASE
      WHEN party_id LIKE '%lucky%'  THEN 'feeling_lucky'
      WHEN party_id LIKE '%momo%'   THEN 'momentum'
    END AS strategy
  FROM long_trades
  WHERE party_id LIKE '%lucky%' OR party_id LIKE '%momo%'   -- keep only the two strategies
),
avg_intrinsic AS (
  SELECT
    strategy,
    AVG(intrinsic_value) AS avg_intrinsic_value
  FROM classified
  GROUP BY strategy
)
-- difference in average intrinsic value (feeling-lucky − momentum)
SELECT
  (SELECT avg_intrinsic_value FROM avg_intrinsic WHERE strategy = 'feeling_lucky')
  -
  (SELECT avg_intrinsic_value FROM avg_intrinsic WHERE strategy = 'momentum')
    AS avg_intrinsic_value_difference;