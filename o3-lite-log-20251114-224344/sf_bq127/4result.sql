WITH BASE_FAMILY AS (       /* families whose 1st publication appeared in Jan-2015 */
    SELECT
        "family_id",
        MIN("publication_date")          AS earliest_pub_date
    FROM PATENTS_GOOGLE.PATENTS_GOOGLE.PUBLICATIONS
    GROUP BY "family_id"
    HAVING earliest_pub_date BETWEEN 20150101 AND 20150131
),

/* all publications that belong to the selected families */
FAMILY_PUBS AS (
    SELECT
        p."family_id",
        p."publication_number",
        p."country_code"
    FROM PATENTS_GOOGLE.PATENTS_GOOGLE.PUBLICATIONS p
    JOIN BASE_FAMILY bf
          ON p."family_id" = bf."family_id"
),

/* CPC codes of those families */
FAMILY_CPC AS (
    SELECT
        p."family_id",
        TRIM(fc.value:"code"::STRING)            AS cpc_code
    FROM PATENTS_GOOGLE.PATENTS_GOOGLE.PUBLICATIONS p
    JOIN BASE_FAMILY bf
          ON p."family_id" = bf."family_id",
         LATERAL FLATTEN ( INPUT => p."cpc" ) fc
    WHERE fc.value:"code" IS NOT NULL
),

/* IPC codes of those families */
FAMILY_IPC AS (
    SELECT
        p."family_id",
        TRIM(fi.value:"code"::STRING)            AS ipc_code
    FROM PATENTS_GOOGLE.PATENTS_GOOGLE.PUBLICATIONS p
    JOIN BASE_FAMILY bf
          ON p."family_id" = bf."family_id",
         LATERAL FLATTEN ( INPUT => p."ipc" ) fi
    WHERE fi.value:"code" IS NOT NULL
),

/* publications that the target families CITE (forward references) */
CITATION_LIST AS (
    SELECT
        p."family_id"                                        AS source_family_id,
        ct.value:"publication_number"::STRING                AS cited_pub_num
    FROM PATENTS_GOOGLE.PATENTS_GOOGLE.PUBLICATIONS p
    JOIN BASE_FAMILY bf
          ON p."family_id" = bf."family_id",
         LATERAL FLATTEN ( INPUT => p."citation" ) ct
    WHERE ct.value:"publication_number" IS NOT NULL
          AND ct.value:"publication_number"::STRING <> ''
),

CITED_FAMILY AS (      /* families that are cited by our family */
    SELECT DISTINCT
        cl.source_family_id          AS family_id,
        tgt."family_id"              AS cited_family_id
    FROM CITATION_LIST cl
    JOIN PATENTS_GOOGLE.PATENTS_GOOGLE.PUBLICATIONS tgt
          ON tgt."publication_number" = cl.cited_pub_num
    WHERE tgt."family_id" IS NOT NULL
          AND tgt."family_id" <> cl.source_family_id
),

/* build inverse list: who cites publications of our families */
INVERSE_CITATION AS (
    SELECT
        p."family_id"                                    AS citing_family_id,
        ic.value:"publication_number"::STRING            AS cited_pub_num
    FROM PATENTS_GOOGLE.PATENTS_GOOGLE.PUBLICATIONS p,
         LATERAL FLATTEN ( INPUT => p."citation" ) ic
    WHERE ic.value:"publication_number" IS NOT NULL
          AND ic.value:"publication_number"::STRING <> ''
),

CITING_FAMILY AS (     /* families that cite our family */
    SELECT DISTINCT
        ic.citing_family_id,
        fp."family_id"          AS target_family_id
    FROM INVERSE_CITATION ic
    JOIN FAMILY_PUBS fp
          ON fp."publication_number" = ic.cited_pub_num
    WHERE ic.citing_family_id <> fp."family_id"
)

/* ----------  final result  ---------- */
SELECT
    bf."family_id",
    bf.earliest_pub_date                                                          AS earliest_publication_date,

    /* publication numbers */
    ( SELECT LISTAGG(DISTINCT fp."publication_number", ',') WITHIN GROUP (ORDER BY fp."publication_number")
        FROM FAMILY_PUBS fp
        WHERE fp."family_id" = bf."family_id"
    )                                                                             AS publication_numbers,

    /* country codes */
    ( SELECT LISTAGG(DISTINCT fp."country_code", ',') WITHIN GROUP (ORDER BY fp."country_code")
        FROM FAMILY_PUBS fp
        WHERE fp."family_id" = bf."family_id"
    )                                                                             AS country_codes,

    /* CPC codes */
    ( SELECT LISTAGG(DISTINCT fc.cpc_code, ',') WITHIN GROUP (ORDER BY fc.cpc_code)
        FROM FAMILY_CPC fc
        WHERE fc."family_id" = bf."family_id"
    )                                                                             AS cpc_codes,

    /* IPC codes */
    ( SELECT LISTAGG(DISTINCT fi.ipc_code, ',') WITHIN GROUP (ORDER BY fi.ipc_code)
        FROM FAMILY_IPC fi
        WHERE fi."family_id" = bf."family_id"
    )                                                                             AS ipc_codes,

    /* families this family cites */
    ( SELECT LISTAGG(DISTINCT cited_family_id, ',') WITHIN GROUP (ORDER BY cited_family_id)
        FROM CITED_FAMILY cf
        WHERE cf.family_id = bf."family_id"
    )                                                                             AS cited_family_ids,

    /* families that cite this family */
    ( SELECT LISTAGG(DISTINCT citing_family_id, ',') WITHIN GROUP (ORDER BY citing_family_id)
        FROM CITING_FAMILY cfy
        WHERE cfy.target_family_id = bf."family_id"
    )                                                                             AS citing_family_ids

FROM BASE_FAMILY bf
ORDER BY bf."family_id";