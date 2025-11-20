WITH career_spans AS (
    SELECT
        player_id,
        /* Years part */
        CAST(ABS(CAST(substr("final_game",1,4) AS INTEGER) - 
                 CAST(substr("debut",1,4) AS INTEGER)) AS REAL) +
        /* Months part (rounded to 2 decimals before adding) */
        ROUND(
            ABS(CAST(substr("final_game",6,2) AS INTEGER) - 
                CAST(substr("debut",6,2) AS INTEGER)) / 12.0,
            2
        ) +
        /* Days part (rounded to 2 decimals before adding) */
        ROUND(
            ABS(CAST(substr("final_game",9,2) AS INTEGER) - 
                CAST(substr("debut",9,2) AS INTEGER)) / 365.0,
            2
        ) AS span
    FROM player
    WHERE "debut" IS NOT NULL 
      AND "final_game" IS NOT NULL 
      AND "debut" <> '' 
      AND "final_game" <> ''
)
SELECT 
    ROUND(AVG(span), 4) AS average_career_span
FROM career_spans;