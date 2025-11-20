WITH avg_salary_per_rank AS (
    SELECT
        "FacRank",
        AVG("FacSalary") AS avg_salary
    FROM
        "university_faculty"
    GROUP BY
        "FacRank"
),
salary_diffs AS (
    SELECT
        uf."FacRank",
        uf."FacFirstName",
        uf."FacLastName",
        uf."FacSalary",
        ABS(uf."FacSalary" - asp.avg_salary) AS diff_from_avg
    FROM
        "university_faculty" uf
        JOIN avg_salary_per_rank asp
            ON uf."FacRank" = asp."FacRank"
),
min_diff_per_rank AS (
    SELECT
        "FacRank",
        MIN(diff_from_avg) AS min_diff
    FROM
        salary_diffs
    GROUP BY
        "FacRank"
)
SELECT
    sd."FacRank",
    sd."FacFirstName",
    sd."FacLastName",
    sd."FacSalary"
FROM
    salary_diffs sd
    JOIN min_diff_per_rank md
        ON sd."FacRank" = md."FacRank"
        AND sd.diff_from_avg = md.min_diff
ORDER BY
    sd."FacRank",
    sd."FacLastName",
    sd."FacFirstName";