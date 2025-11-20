WITH driver_totals AS (          -- points per driver & season
    SELECT  r.year,
            res.driver_id,
            SUM(res.points) AS total_points
    FROM    results AS res
    JOIN    races   AS r ON r.race_id = res."race_id"
    GROUP BY r.year,
             res.driver_id
),
driver_champ AS (                -- top-scoring driver each season
    SELECT  year,
            driver_id,
            total_points
    FROM   (
        SELECT  dt.*,
                ROW_NUMBER() OVER (PARTITION BY year
                                   ORDER BY total_points DESC) AS rn
        FROM    driver_totals dt
    )
    WHERE   rn = 1
),
constructor_totals AS (          -- points per constructor & season
    SELECT  r.year,
            cr.constructor_id,
            SUM(cr.points) AS total_points
    FROM    constructor_results AS cr
    JOIN    races              AS r ON r.race_id = cr."race_id"
    GROUP BY r.year,
             cr.constructor_id
),
constructor_champ AS (           -- top-scoring constructor each season
    SELECT  year,
            constructor_id,
            total_points
    FROM   (
        SELECT  ct.*,
                ROW_NUMBER() OVER (PARTITION BY year
                                   ORDER BY total_points DESC) AS rn
        FROM    constructor_totals ct
    )
    WHERE   rn = 1
)
SELECT  dc.year,
        dr.forename || ' ' || dr.surname     AS driver_full_name,
        dc.total_points                      AS driver_points,
        c.name                               AS constructor_name,
        cc.total_points                      AS constructor_points
FROM        driver_champ      dc
JOIN        drivers           dr  ON dr.driver_id      = dc.driver_id
JOIN        constructor_champ cc  ON cc.year           = dc.year
JOIN        constructors      c   ON c.constructor_id  = cc.constructor_id
ORDER BY    dc.year;