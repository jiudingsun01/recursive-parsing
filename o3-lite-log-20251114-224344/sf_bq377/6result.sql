WITH json_files AS (
    SELECT 
        TRY_PARSE_JSON("content")            AS parsed_json
    FROM GITHUB_REPOS.GITHUB_REPOS.SAMPLE_CONTENTS
    WHERE "content" ILIKE '%"require"%'
),
required_pkgs AS (
    SELECT 
        f.value:key::string  AS package_name
    FROM json_files jf,
         LATERAL FLATTEN(input => jf.parsed_json:"require") f
    WHERE jf.parsed_json IS NOT NULL          -- keep only successfully-parsed JSON
)
SELECT 
    package_name,
    COUNT(*) AS frequency
FROM required_pkgs
GROUP BY package_name
ORDER BY frequency DESC;