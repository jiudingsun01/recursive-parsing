/*--------------------------------------------------------------------
  Intrinsic value per trade  = StrikePrice – LastPx
  Strategy                    = value found in PartyID when PartyRole 
                                is 'ALGO STRATEGY'
  We compare the average intrinsic value for LONG-side trades whose
  strategy is FEELING-LUCKY versus MOMENTUM, then compute the
  difference (how much higher the former is than the latter).
--------------------------------------------------------------------*/
WITH intrinsic_values AS (
  SELECT
    UPPER(p.PartyID)                          AS strategy,
    t.StrikePrice - t.LastPx                  AS intrinsic_value
  FROM `bigquery-public-data.cymbal_investments.trade_capture_report` AS t
  CROSS JOIN UNNEST(t.Sides)  AS s            -- explode sides
  CROSS JOIN UNNEST(s.PartyIDs) AS p          -- explode party IDs
  WHERE s.Side = 'LONG'                       -- only long-side trades
    AND p.PartyRole = 'ALGO STRATEGY'         -- identify strategy tag
    AND UPPER(p.PartyID) IN ('FEELING-LUCKY', 'MOMENTUM')
)

SELECT
  ROUND(AVG(CASE WHEN strategy = 'FEELING-LUCKY' THEN intrinsic_value END), 4)
        AS avg_intrinsic_feeling_lucky,
  ROUND(AVG(CASE WHEN strategy = 'MOMENTUM'     THEN intrinsic_value END), 4)
        AS avg_intrinsic_momentum,
  ROUND(
        AVG(CASE WHEN strategy = 'FEELING-LUCKY' THEN intrinsic_value END) -
        AVG(CASE WHEN strategy = 'MOMENTUM'     THEN intrinsic_value END)
       , 4)                                   AS higher_by
FROM intrinsic_values;