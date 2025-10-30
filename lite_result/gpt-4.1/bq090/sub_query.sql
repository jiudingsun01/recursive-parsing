SELECT
  TradeReportID,
  CASE 
    WHEN SenderCompID LIKE '%LUCKY%' THEN 'feeling-lucky'
    WHEN SenderCompID LIKE '%MOMO%' THEN 'momentum'
    ELSE NULL
  END AS strategy_type,
  LastPx - StrikePrice AS intrinsic_value
FROM `bigquery-public-data.cymbal_investments.trade_capture_report`
WHERE EXISTS (
  SELECT 1
  FROM UNNEST(Sides) AS side
  WHERE side.Side = 'LONG'
)
AND (
  SenderCompID LIKE '%LUCKY%'
  OR SenderCompID LIKE '%MOMO%'
)