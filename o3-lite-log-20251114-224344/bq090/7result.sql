WITH long_side_trades AS (
  SELECT
    /* intrinsic value = close (StrikePrice) – open (LastPx) */
    (t.StrikePrice - t.LastPx)                                          AS intrinsic_value,
    
    /* infer the trading strategy from the first four characters
       of the PartyID (e.g. MOMO…  → momentum, LUCK… / FL… → feeling-lucky) */
    CASE
      WHEN REGEXP_CONTAINS(UPPER(p.PartyID), r'^MOMO')            THEN 'momentum'
      WHEN REGEXP_CONTAINS(UPPER(p.PartyID), r'^LUCK')            THEN 'feeling-lucky'
      WHEN REGEXP_CONTAINS(UPPER(p.PartyID), r'^FL')              THEN 'feeling-lucky'
    END                                                              AS strategy
  FROM `bigquery-public-data.cymbal_investments.trade_capture_report` AS t
  CROSS JOIN UNNEST(t.Sides)  AS s
  CROSS JOIN UNNEST(s.PartyIDs) AS p
  WHERE s.Side = 'LONG'                 -- consider only long-side trades
)
, avg_values AS (
  SELECT
    strategy,
    AVG(intrinsic_value) AS avg_intrinsic_value
  FROM long_side_trades
  WHERE strategy IN ('feeling-lucky', 'momentum')   -- keep only the two strategies of interest
  GROUP BY strategy
)
SELECT
  ROUND(
    (SELECT avg_intrinsic_value FROM avg_values WHERE strategy = 'feeling-lucky')
    -
    (SELECT avg_intrinsic_value FROM avg_values WHERE strategy = 'momentum')
  , 4) AS avg_intrinsic_value_difference;