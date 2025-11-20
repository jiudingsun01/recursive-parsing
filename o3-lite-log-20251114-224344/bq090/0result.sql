WITH long_side_trades AS (
  SELECT
    -- Derive trading strategy from the PartyID (e.g. “…MOMO…” = momentum, “…LUCKY…” = feeling-lucky)  
    CASE
      WHEN LOWER(p.PartyID) LIKE '%momo%'  THEN 'momentum'
      WHEN LOWER(p.PartyID) LIKE '%lucky%' THEN 'feeling-lucky'
    END                                              AS strategy,
    -- Intrinsic value for a long position = (close price – entry price) * quantity
    (t.StrikePrice - t.LastPx) * t.Quantity          AS intrinsic_value
  FROM `bigquery-public-data.cymbal_investments.trade_capture_report` AS t
  CROSS JOIN UNNEST(t.Sides)  AS s
  CROSS JOIN UNNEST(s.PartyIDs) AS p
  WHERE s.Side = 'LONG'               -- only long-side trades
    AND (
         LOWER(p.PartyID) LIKE '%momo%'   -- momentum strategy
         OR LOWER(p.PartyID) LIKE '%lucky%' -- feeling-lucky strategy
    )
)
SELECT
  ROUND(
    AVG(CASE WHEN strategy = 'feeling-lucky' THEN intrinsic_value END)
    -
    AVG(CASE WHEN strategy = 'momentum'      THEN intrinsic_value END)
  , 4) AS avg_intrinsic_value_difference
FROM long_side_trades;