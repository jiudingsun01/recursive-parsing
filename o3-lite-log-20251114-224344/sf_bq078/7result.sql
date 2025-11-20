SELECT DISTINCT
       t."approvedSymbol"
FROM   (
          SELECT *
          FROM   (
                    SELECT "targetId",
                           "score"
                    FROM   OPEN_TARGETS_PLATFORM_2.OPEN_TARGETS_PLATFORM."ASSOCIATIONBYDATASOURCEDIRECT"
                    WHERE  "diseaseId"   = 'EFO_0000676'
                       AND LOWER("datasourceId") = 'impc'
                    UNION ALL
                    SELECT "targetId",
                           "score"
                    FROM   OPEN_TARGETS_PLATFORM_2.OPEN_TARGETS_PLATFORM."ASSOCIATIONBYDATASOURCEINDIRECT"
                    WHERE  "diseaseId"   = 'EFO_0000676'
                       AND LOWER("datasourceId") = 'impc'
                 )
          QUALIFY "score" = MAX("score") OVER ()
       ) s
JOIN   OPEN_TARGETS_PLATFORM_2.OPEN_TARGETS_PLATFORM."TARGETS" t
  ON  t."id" = s."targetId";