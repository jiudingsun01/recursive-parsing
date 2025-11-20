WITH exploded AS (
  -- Flatten nested arrays/structs to one row per trade-side-party
  SELECT
    tcr.TradeReportID,
    tcr.LastPx,
    tcr.StrikePrice,
    (tcr.LastPx - tcr.StrikePrice) AS intrinsic_value,
    s.Side                       AS side,
    LOWER(pid.PartyID)           AS party_id
  FROM `bigquery-public-data.cymbal_investments.trade_capture_report` AS tcr
  CROSS JOIN UNNEST(tcr.Sides)  AS s
  CROSS JOIN UNNEST(s.PartyIDs) AS pid
),
classified AS (
  -- Keep only rows whose PartyID lets us identify the algo strategy
  SELECT
    intrinsic_value,
    side,
    CASE
      WHEN party_id LIKE '%lucky%' THEN 'feeling-lucky'
      WHEN party_id LIKE '%momo%'  THEN 'momentum'
    END AS strategy
  FROM exploded
  WHERE party_id LIKE '%lucky%' OR party_id LIKE '%momo%'
),
avg_by_strategy AS (
  -- Average intrinsic value for each strategy restricted to LONG side
  SELECT
    strategy,
    AVG(intrinsic_value) AS avg_intrinsic
  FROM classified
  WHERE side = 'LONG'
  GROUP BY strategy
),
pivoted AS (
  -- Pivot the two strategies into separate columns for easy subtraction
  SELECT
    MAX(CASE WHEN strategy = 'feeling-lucky' THEN avg_intrinsic END) AS feeling_lucky_avg,
    MAX(CASE WHEN strategy = 'momentum'      THEN avg_intrinsic END) AS momentum_avg
  FROM avg_by_strategy
)
SELECT
  ROUND(feeling_lucky_avg - momentum_avg, 4) AS avg_intrinsic_value_difference
FROM pivoted;