WITH repos_without_python AS (
    SELECT
        "repo_name"
    FROM
        GITHUB_REPOS.GITHUB_REPOS.LANGUAGES
    GROUP BY
        "repo_name"
    HAVING
        /* keep only repos whose language list contains no occurrence of 'python' */
        SUM( CASE WHEN LOWER(TO_VARCHAR("language")) LIKE '%python%' THEN 1 ELSE 0 END ) = 0
),
readme_files AS (
    /* files coming from repos that don't use any 'python' language
       and whose paths include 'readme.md' (case–insensitive) */
    SELECT
        sc."sample_repo_name",
        sc."sample_path",
        sc."content"
    FROM
        GITHUB_REPOS.GITHUB_REPOS.SAMPLE_CONTENTS      sc
        JOIN repos_without_python                      r
          ON sc."sample_repo_name" = r."repo_name"
    WHERE
        LOWER(sc."sample_path") LIKE '%readme.md%'
)
SELECT
    /* proportion of readme.md files that contain 'copyright (c)' */
    COUNT_IF( LOWER("content") LIKE '%copyright (c)%' )::FLOAT
    / NULLIF(COUNT(*), 0)  AS proportion
FROM
    readme_files;