WITH rank_avg AS (
    /* 1. Calculate the average salary for each faculty rank */
    SELECT 
        "FacRank",
        AVG("FacSalary") AS avg_salary
    FROM "university_faculty"
    GROUP BY "FacRank"
),
rank_diff AS (
    /* 2. For every faculty member, compute the absolute difference
          from their rank’s average salary */
    SELECT
        f."FacRank",
        f."FacFirstName",
        f."FacLastName",
        f."FacSalary",
        ABS(f."FacSalary" - ra.avg_salary) AS diff_from_avg,
        /* 3. Rank faculty within each rank by closeness to the average */
        ROW_NUMBER() OVER (
            PARTITION BY f."FacRank"
            ORDER BY ABS(f."FacSalary" - ra.avg_salary)
        ) AS rn
    FROM "university_faculty" f
    JOIN rank_avg ra
      ON f."FacRank" = ra."FacRank"
)
SELECT
    "FacRank",
    "FacFirstName",
    "FacLastName",
    "FacSalary"
FROM rank_diff
WHERE rn = 1;