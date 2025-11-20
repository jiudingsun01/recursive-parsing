WITH exploded AS (
  -- Break out the nested Side and PartyID information
  SELECT
    t.TradeReportID,
    t.StrikePrice,
    t.LastPx,
    s.Side,
    p.PartyID
  FROM
    `bigquery-public-data.cymbal_investments.trade_capture_report` AS t
  CROSS JOIN UNNEST(t.Sides)           AS s          -- side-level
  CROSS JOIN UNNEST(s.PartyIDs)        AS p          -- party-level
),
classified AS (
  /*  Aggregate back to the trade level and
      determine (a) whether it is a LONG trade,
      (b) which strategy the trade belongs to.                                     */
  SELECT
    TradeReportID,
    ANY_VALUE(StrikePrice)              AS StrikePrice,
    ANY_VALUE(LastPx)                   AS LastPx,
    MAX(IF(Side = 'LONG', 1, 0))        AS is_long,
    MAX(IF(PartyID LIKE '%LUCKY%', 1, 0)) AS is_feeling_lucky,
    MAX(IF(PartyID LIKE '%MOMO%',  1, 0)) AS is_momentum
  FROM   exploded
  GROUP BY TradeReportID
),
intrinsic_values AS (
  -- keep only LONG trades that belong to exactly one of the two strategies
  SELECT
    CASE
      WHEN is_feeling_lucky = 1 THEN 'feeling-lucky'
      WHEN is_momentum      = 1 THEN 'momentum'
    END                                   AS strategy,
    (StrikePrice - LastPx)                AS intrinsic_value
  FROM  classified
  WHERE
        is_long = 1
    AND (is_feeling_lucky = 1 OR is_momentum = 1)
)
SELECT
  ROUND(
        AVG(CASE WHEN strategy = 'feeling-lucky' THEN intrinsic_value END)
      - AVG(CASE WHEN strategy = 'momentum'      THEN intrinsic_value END),
      4)                                    AS avg_intrinsic_value_difference
FROM intrinsic_values;