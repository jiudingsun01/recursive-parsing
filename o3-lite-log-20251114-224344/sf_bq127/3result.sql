/*--------------------------------------------------------------
  Families whose very first publication occurred in Jan-2015
  and the required details about their publications, codes,
  and citation relationships.
--------------------------------------------------------------*/

WITH publications AS (
    SELECT  "family_id",
            "publication_number",
            "publication_date",
            "country_code",
            "cpc",
            "ipc",
            "citation"
    FROM    PATENTS_GOOGLE.PATENTS_GOOGLE.PUBLICATIONS
),

/* ---------- 1. Earliest-date filter (Jan-2015) ----------------*/
fam_earliest AS (
    SELECT  "family_id",
            MIN("publication_date") AS "earliest_pub_date"
    FROM    publications
    GROUP BY "family_id"
    HAVING  MIN("publication_date") BETWEEN 20150101 AND 20150131
),

/* ---------- 2. Publication numbers & country codes ------------*/
pubs_details AS (
    SELECT  "family_id",
            LISTAGG(DISTINCT "publication_number", ',')
                WITHIN GROUP (ORDER BY "publication_number")  AS "pub_numbers",
            LISTAGG(DISTINCT "country_code", ',')
                WITHIN GROUP (ORDER BY "country_code")        AS "country_codes"
    FROM    publications
    GROUP BY "family_id"
),

/* ---------- 3. CPC codes --------------------------------------*/
cpc_codes AS (
    SELECT  p."family_id",
            LISTAGG(DISTINCT TRIM(c.value:"code"::STRING), ',')
                WITHIN GROUP (ORDER BY TRIM(c.value:"code"::STRING)) AS "cpc_codes"
    FROM    publications p,
            LATERAL FLATTEN(INPUT => p."cpc") c
    WHERE   c.value:"code" IS NOT NULL
    GROUP BY p."family_id"
),

/* ---------- 4. IPC codes --------------------------------------*/
ipc_codes AS (
    SELECT  p."family_id",
            LISTAGG(DISTINCT TRIM(i.value:"code"::STRING), ',')
                WITHIN GROUP (ORDER BY TRIM(i.value:"code"::STRING)) AS "ipc_codes"
    FROM    publications p,
            LATERAL FLATTEN(INPUT => p."ipc") i
    WHERE   i.value:"code" IS NOT NULL
    GROUP BY p."family_id"
),

/* ---------- 5. Publication-level citations mapped to families --*/
citations AS (
    SELECT  p."family_id"                                        AS "source_family_id",
            TRIM(c.value:"publication_number"::STRING)           AS "target_pub"
    FROM    publications p,
            LATERAL FLATTEN(INPUT => p."citation") c
    WHERE   c.value:"publication_number" IS NOT NULL
          AND TRIM(c.value:"publication_number"::STRING) <> ''
),
pub_to_family AS (
    SELECT  "publication_number", "family_id"
    FROM    publications
),
citations_mapped AS (
    SELECT  c."source_family_id",
            pf."family_id" AS "target_family_id"
    FROM    citations c
    JOIN    pub_to_family pf
          ON pf."publication_number" = c."target_pub"
    WHERE   pf."family_id" IS NOT NULL
          AND pf."family_id" <> c."source_family_id"   -- exclude self-citations
),

/* ---------- 6. Outgoing (families cited) ----------------------*/
families_cited AS (
    SELECT  "source_family_id"                                   AS "family_id",
            LISTAGG(DISTINCT "target_family_id", ',')
               WITHIN GROUP (ORDER BY "target_family_id")        AS "families_cited"
    FROM    citations_mapped
    GROUP BY "source_family_id"
),

/* ---------- 7. Incoming (families citing) ---------------------*/
families_citing AS (
    SELECT  "target_family_id"                                   AS "family_id",
            LISTAGG(DISTINCT "source_family_id", ',')
               WITHIN GROUP (ORDER BY "source_family_id")        AS "families_citing"
    FROM    citations_mapped
    GROUP BY "target_family_id"
)

/* ---------- 8. Assemble final result --------------------------*/
SELECT  f."family_id",
        f."earliest_pub_date",
        COALESCE(pd."pub_numbers"   , '') AS "publication_numbers",
        COALESCE(pd."country_codes" , '') AS "country_codes",
        COALESCE(cc."cpc_codes"     , '') AS "cpc_codes",
        COALESCE(ic."ipc_codes"     , '') AS "ipc_codes",
        COALESCE(fc."families_cited", '') AS "families_cited",
        COALESCE(fi."families_citing", '') AS "families_citing"
FROM    fam_earliest          f
LEFT JOIN pubs_details        pd ON pd."family_id" = f."family_id"
LEFT JOIN cpc_codes           cc ON cc."family_id" = f."family_id"
LEFT JOIN ipc_codes           ic ON ic."family_id" = f."family_id"
LEFT JOIN families_cited      fc ON fc."family_id" = f."family_id"
LEFT JOIN families_citing     fi ON fi."family_id" = f."family_id"
ORDER BY f."family_id";