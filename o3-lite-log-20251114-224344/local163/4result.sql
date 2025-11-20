WITH avg_salary_per_rank AS (
    SELECT 
        "FacRank",
        AVG("FacSalary") AS avg_salary
    FROM "university_faculty"
    GROUP BY "FacRank"
),
faculty_with_diff AS (
    SELECT
        f."FacRank",
        f."FacFirstName",
        f."FacLastName",
        f."FacSalary",
        ABS(f."FacSalary" - a.avg_salary) AS diff_to_avg
    FROM "university_faculty" f
    JOIN avg_salary_per_rank a
      ON f."FacRank" = a."FacRank"
),
min_diff_per_rank AS (
    SELECT
        "FacRank",
        MIN(diff_to_avg) AS min_diff
    FROM faculty_with_diff
    GROUP BY "FacRank"
)
SELECT
    f."FacRank"     AS rank,
    f."FacFirstName" AS first_name,
    f."FacLastName"  AS last_name,
    f."FacSalary"    AS salary
FROM faculty_with_diff f
JOIN min_diff_per_rank m
  ON f."FacRank" = m."FacRank"
 AND f.diff_to_avg = m.min_diff
ORDER BY rank, last_name, first_name;