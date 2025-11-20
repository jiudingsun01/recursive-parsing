WITH rank_avg AS (
    -- 1. average salary for each rank
    SELECT
        "FacRank",
        AVG("FacSalary") AS avg_salary
    FROM "university_faculty"
    GROUP BY "FacRank"
),
rank_diff AS (
    -- 2. distance of every faculty salary from its rank‐average
    SELECT
        uf."FacRank",
        uf."FacFirstName",
        uf."FacLastName",
        uf."FacSalary",
        ABS(uf."FacSalary" - ra.avg_salary) AS diff_from_avg
    FROM "university_faculty" AS uf
    JOIN rank_avg AS ra
      ON uf."FacRank" = ra."FacRank"
),
min_diff AS (
    -- 3. smallest distance within each rank
    SELECT
        "FacRank",
        MIN(diff_from_avg) AS min_diff
    FROM rank_diff
    GROUP BY "FacRank"
)
-- 4. faculty whose salaries are closest to their rank’s average
SELECT
    rd."FacRank",
    rd."FacFirstName",
    rd."FacLastName",
    rd."FacSalary"
FROM rank_diff AS rd
JOIN min_diff AS md
  ON rd."FacRank" = md."FacRank"
 AND rd.diff_from_avg = md.min_diff
ORDER BY rd."FacRank", rd."FacLastName", rd."FacFirstName";