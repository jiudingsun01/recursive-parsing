SELECT
  pk.value::string AS "PACKAGE_NAME",
  COUNT(*)         AS "FREQUENCY"
FROM  (
        /* keep only *.json files whose content parses as valid JSON
           and actually contains a "require" section                    */
        SELECT TRY_PARSE_JSON("content") AS json_content
        FROM   GITHUB_REPOS.GITHUB_REPOS.SAMPLE_CONTENTS
        WHERE  "sample_path" ILIKE '%.json'
      ) AS j,
      LATERAL FLATTEN( input => OBJECT_KEYS( j.json_content:"require") ) AS pk
WHERE  j.json_content:"require" IS NOT NULL
GROUP BY pk.value::string
ORDER BY "FREQUENCY" DESC;