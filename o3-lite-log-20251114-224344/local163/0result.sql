WITH avg_salary_per_rank AS (
    SELECT
        FacRank,
        AVG(FacSalary) AS avg_salary
    FROM university_faculty
    GROUP BY FacRank
),
faculty_with_diff AS (
    SELECT
        uf.FacRank,
        uf.FacFirstName,
        uf.FacLastName,
        uf.FacSalary,
        ABS(uf.FacSalary - asp.avg_salary) AS salary_diff,
        MIN(ABS(uf.FacSalary - asp.avg_salary)) OVER (PARTITION BY uf.FacRank) AS min_diff_in_rank
    FROM university_faculty AS uf
    JOIN avg_salary_per_rank AS asp
        ON uf.FacRank = asp.FacRank
)
SELECT
    FacRank  AS rank,
    FacFirstName AS first_name,
    FacLastName  AS last_name,
    FacSalary    AS salary
FROM faculty_with_diff
WHERE salary_diff = min_diff_in_rank
ORDER BY rank, last_name, first_name;