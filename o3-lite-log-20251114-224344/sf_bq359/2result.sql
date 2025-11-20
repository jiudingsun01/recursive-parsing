WITH primary_language AS (
    /* explode the JSON array that lists languages per repository */
    SELECT
        "repo_name",
        /* name of the language – handle the two common key names */
        COALESCE(
            l.value:"language"::STRING,      -- e.g. {"language":"JavaScript","bytes":123}
            l.value:"name"::STRING           -- e.g. {"name":"JavaScript","bytes":123}
        )                                     AS lang_name,
        /* bytes of code for the language (used for ranking) */
        COALESCE(l.value:"bytes"::NUMBER, 0)  AS bytes,
        ROW_NUMBER() OVER (
            PARTITION BY "repo_name"
            ORDER BY COALESCE(l.value:"bytes"::NUMBER, 0) DESC
        )                                     AS lang_rank
    FROM GITHUB_REPOS.GITHUB_REPOS.LANGUAGES,
         LATERAL FLATTEN(input => "language") l
),
javascript_repos AS (
    /* keep only repositories whose primary language is JavaScript */
    SELECT "repo_name"
    FROM primary_language
    WHERE lang_rank = 1
      AND lang_name = 'JavaScript'
),
commit_counts AS (
    /* count commits per repository */
    SELECT
        "repo_name",
        COUNT(*) AS commit_count
    FROM GITHUB_REPOS.GITHUB_REPOS.SAMPLE_COMMITS
    GROUP BY "repo_name"
)
SELECT
    c."repo_name",
    c.commit_count
FROM commit_counts c
JOIN javascript_repos j
  ON c."repo_name" = j."repo_name"
ORDER BY c.commit_count DESC
LIMIT 2;