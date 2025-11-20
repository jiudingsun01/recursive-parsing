WITH long_side_trades AS (
  SELECT
    LastPx - StrikePrice AS intrinsic_value,
    -- pull the (first) PartyID to identify the strategy
    LOWER(
      (SELECT p.PartyID 
       FROM UNNEST(Sides) s 
       CROSS JOIN UNNEST(s.PartyIDs) p 
       LIMIT 1)
    )                                               AS party_id
  FROM `bigquery-public-data.cymbal_investments.trade_capture_report`
  -- keep only trades whose Sides array contains a LONG side
  WHERE EXISTS (
          SELECT 1 
          FROM UNNEST(Sides) s
          WHERE LOWER(s.Side) = 'long'
        )
),
classified AS (
  SELECT
    intrinsic_value,
    CASE
      WHEN party_id LIKE '%lucky%' THEN 'feeling-lucky'
      WHEN party_id LIKE '%momo%'  THEN 'momentum'
    END AS strategy
  FROM long_side_trades
  WHERE party_id IS NOT NULL
)
SELECT
  ROUND(
    AVG(CASE WHEN strategy = 'feeling-lucky' THEN intrinsic_value END)
    -
    AVG(CASE WHEN strategy = 'momentum' THEN intrinsic_value END)
  , 4) AS avg_intrinsic_value_difference
FROM classified
WHERE strategy IN ('feeling-lucky', 'momentum');