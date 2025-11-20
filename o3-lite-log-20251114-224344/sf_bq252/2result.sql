WITH swift_files AS (
    SELECT
        "id",
        "repo_name"
    FROM GITHUB_REPOS.GITHUB_REPOS.SAMPLE_FILES
    WHERE "path" ILIKE '%.swift'          -- keep only Swift source files
), swift_join AS (
    SELECT
        sf."repo_name",
        sc."copies"
    FROM swift_files sf
    JOIN GITHUB_REPOS.GITHUB_REPOS.SAMPLE_CONTENTS sc
      ON sc."id" = sf."id"
    WHERE sc."binary" IS NULL OR sc."binary" = FALSE   -- non-binary only
), max_copies AS (
    SELECT MAX("copies") AS max_copies
    FROM swift_join
)
SELECT sj."repo_name"
FROM swift_join sj
JOIN max_copies mc
  ON sj."copies" = mc.max_copies
LIMIT 1;