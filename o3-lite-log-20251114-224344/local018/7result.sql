WITH collisions_year AS (
    SELECT 
        c.case_id,
        ci.db_year,
        c.pcf_violation_category
    FROM collisions AS c
    JOIN case_ids  AS ci
      ON ci.case_id = c.case_id
    WHERE c.pcf_violation_category IS NOT NULL
),
/* Most common primary collision-factor violation category in 2021 */
top_category AS (
    SELECT pcf_violation_category AS category
    FROM   collisions_year
    WHERE  db_year = 2021
    GROUP  BY pcf_violation_category
    ORDER  BY COUNT(*) DESC
    LIMIT 1
),
/* Total collisions in 2011 and 2021 */
year_totals AS (
    SELECT db_year,
           COUNT(*) AS total_cnt
    FROM   collisions_year
    WHERE  db_year IN (2011, 2021)
    GROUP  BY db_year
),
/* Collisions involving the 2021 top category in 2011 and 2021 */
cat_totals AS (
    SELECT cy.db_year,
           COUNT(*) AS cat_cnt
    FROM   collisions_year AS cy
    JOIN   top_category AS tc
           ON cy.pcf_violation_category = tc.category
    WHERE  cy.db_year IN (2011, 2021)
    GROUP  BY cy.db_year
),
/* Percentage shares of that category in each year */
shares AS (
    SELECT 
        yt.db_year,
        100.0 * ct.cat_cnt / yt.total_cnt AS share_pct
    FROM   year_totals AS yt
    JOIN   cat_totals AS ct USING (db_year)
)
/* Percentage-point decrease from 2011 to 2021 */
SELECT 
    ROUND(
        (SELECT share_pct FROM shares WHERE db_year = 2011) -
        (SELECT share_pct FROM shares WHERE db_year = 2021),
        4
    ) AS percentage_point_decrease;