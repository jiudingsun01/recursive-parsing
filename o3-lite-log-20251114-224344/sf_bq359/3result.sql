WITH primary_language AS (
    /* explode the language column and capture language name + byte count
       handling both possible GitHub API formats:
       1) OBJECT  : {"JavaScript":12345,"HTML":234}
       2) ARRAY   : [{"name":"JavaScript","bytes":12345}, ...] */
    SELECT
        l."repo_name",
        CASE 
            WHEN TYPEOF(f.value) = 'OBJECT'  THEN f.value:"name"::STRING   -- array style
            ELSE f.key::STRING                                           -- object style
        END                                                    AS language,
        CASE 
            WHEN TYPEOF(f.value) = 'OBJECT' THEN f.value:"bytes"::NUMBER  -- array style
            ELSE f.value::NUMBER                                          -- object style
        END                                                    AS bytes,
        ROW_NUMBER() OVER (PARTITION BY l."repo_name"
                           ORDER BY 
                               CASE 
                                   WHEN TYPEOF(f.value) = 'OBJECT' THEN f.value:"bytes"::NUMBER
                                   ELSE f.value::NUMBER
                               END DESC)                      AS rn
    FROM GITHUB_REPOS.GITHUB_REPOS.LANGUAGES l,
         LATERAL FLATTEN(input => l."language") f
),
js_primary_repos AS (
    /* keep only repos whose primary (rn=1) language is JavaScript */
    SELECT "repo_name"
    FROM primary_language
    WHERE rn = 1
      AND language = 'JavaScript'
),
commit_totals AS (
    SELECT
        sc."repo_name",
        COUNT(*) AS commit_count
    FROM GITHUB_REPOS.GITHUB_REPOS.SAMPLE_COMMITS sc
    GROUP BY sc."repo_name"
)
SELECT
    ct."repo_name",
    ct.commit_count
FROM commit_totals ct
JOIN js_primary_repos jr
  ON ct."repo_name" = jr."repo_name"
ORDER BY
    ct.commit_count DESC
LIMIT 2;