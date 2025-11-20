WITH final_races AS (
    /* race_id of the last round of every season */
    SELECT  r.year,
            r.race_id
    FROM    races AS r
    JOIN   ( SELECT year, MAX(round) AS max_round
             FROM races
             GROUP BY year ) AS mr
           ON  mr.year = r.year
           AND mr.max_round = r.round
),
/* driver points after the final race of each year */
driver_totals AS (
    SELECT  fr.year,
            ds.driver_id,
            d.forename || ' ' || d.surname  AS driver_name,
            ds.points,
            ROW_NUMBER() OVER (PARTITION BY fr.year
                               ORDER BY ds.points DESC, ds.driver_id) AS rn
    FROM    final_races       AS fr
    JOIN    driver_standings  AS ds ON ds.race_id = fr.race_id
    JOIN    drivers           AS d  ON d.driver_id = ds.driver_id
),
/* constructor points after the final race of each year */
constructor_totals AS (
    SELECT  fr.year,
            cs.constructor_id,
            c.name                        AS constructor_name,
            cs.points,
            ROW_NUMBER() OVER (PARTITION BY fr.year
                               ORDER BY cs.points DESC, cs.constructor_id) AS rn
    FROM    final_races            AS fr
    JOIN    constructor_standings  AS cs ON cs.race_id = fr.race_id
    JOIN    constructors           AS c  ON c.constructor_id = cs.constructor_id
)
/* combine yearly top-scoring driver and constructor */
SELECT  d.year,
        d.driver_name,
        c.constructor_name
FROM    driver_totals      AS d
JOIN    constructor_totals AS c
        ON c.year = d.year
WHERE   d.rn = 1
  AND   c.rn = 1
ORDER BY d.year;