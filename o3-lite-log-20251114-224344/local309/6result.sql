WITH driver_year_points AS (          -- season totals for every driver
    SELECT  r.year,
            ds.driver_id,
            MAX(ds.points) AS points           -- points after last race of season
    FROM    driver_standings  ds
    JOIN    races              r  ON r.race_id = ds.race_id
    GROUP BY r.year, ds.driver_id
),
top_driver_per_year AS (              -- best driver each season
    SELECT  year,
            driver_id,
            points
    FROM   (
        SELECT  dyp.*,
                ROW_NUMBER() OVER (PARTITION BY year
                                   ORDER BY points DESC, driver_id) AS rn
        FROM    driver_year_points dyp
    )
    WHERE  rn = 1
),
constructor_year_points AS (         -- season totals for every constructor
    SELECT  r.year,
            cs.constructor_id,
            MAX(cs.points) AS points
    FROM    constructor_standings cs
    JOIN    races                r  ON r.race_id = cs.race_id
    GROUP BY r.year, cs.constructor_id
),
top_constructor_per_year AS (        -- best constructor each season
    SELECT  year,
            constructor_id,
            points
    FROM   (
        SELECT  cyp.*,
                ROW_NUMBER() OVER (PARTITION BY year
                                   ORDER BY points DESC, constructor_id) AS rn
        FROM    constructor_year_points cyp
    )
    WHERE  rn = 1
)
SELECT  td.year,
        COALESCE(de."full_name", d."forename" || ' ' || d."surname") AS driver_full_name,
        c."name"                                                    AS constructor_name
FROM    top_driver_per_year       td
JOIN    drivers                  d   ON d.driver_id = td.driver_id
LEFT JOIN drivers_ext            de  ON de.driver_id = td.driver_id   -- for full_name if available
JOIN    top_constructor_per_year tc  ON tc.year = td.year
JOIN    constructors             c   ON c.constructor_id = tc.constructor_id
ORDER BY td.year;