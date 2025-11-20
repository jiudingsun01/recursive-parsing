WITH next_drives AS (
    /*For every driver-year take each drive (d1) and find the very next drive (d2)
      that starts AFTER the end of d1.  Keep only the closest following drive
      by taking the MIN(first_round).                                             */
    SELECT 
        d1.driver_id,
        d1.year,
        d1.constructor_id      AS prev_constructor_id,
        d1.last_round          AS prev_last_round,
        MIN(d2.first_round)    AS next_first_round
    FROM drives AS d1
    JOIN drives AS d2
      ON d1.driver_id = d2.driver_id
     AND d1.year      = d2.year
     AND d2.first_round > d1.last_round
    GROUP BY
        d1.driver_id,
        d1.year,
        d1.constructor_id,
        d1.last_round
),
gaps AS (
    /*Add data from the “next” drive and work out the hiatus characteristics.*/
    SELECT
        nd.driver_id,
        nd.year,
        nd.prev_constructor_id,
        d2.constructor_id      AS next_constructor_id,
        nd.prev_last_round + 1 AS first_missed_round,
        nd.next_first_round-1  AS last_missed_round,
        (nd.next_first_round - nd.prev_last_round - 1) AS missed_races
    FROM next_drives AS nd
    JOIN drives AS d2
      ON d2.driver_id = nd.driver_id
     AND d2.year      = nd.year
     AND d2.first_round = nd.next_first_round
)
SELECT
    ROUND(AVG(first_missed_round),4) AS avg_first_missed_round,
    ROUND(AVG(last_missed_round),4)  AS avg_last_missed_round
FROM gaps
WHERE missed_races BETWEEN 1 AND 2            -- fewer than three races missed
  AND prev_constructor_id <> next_constructor_id;  -- team change criterion