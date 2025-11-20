WITH family_first_pub AS (                       /* 1. earliest publication for every family */
    SELECT 
        "family_id",
        MIN("publication_date") AS earliest_pub_date
    FROM PATENTS_GOOGLE.PATENTS_GOOGLE.PUBLICATIONS
    GROUP BY "family_id"
),                                               /* 2. families whose first publication was Jan-2015 */
target_families AS (
    SELECT 
        "family_id",
        earliest_pub_date
    FROM family_first_pub
    WHERE earliest_pub_date BETWEEN 20150101 AND 20150131
),                                               /* 3. all publications inside those families */
target_pubs AS (
    SELECT 
        p."family_id",
        p."publication_number",
        p."country_code",
        p."cpc",
        p."ipc",
        p."citation"
    FROM PATENTS_GOOGLE.PATENTS_GOOGLE.PUBLICATIONS p
    JOIN target_families tf
      ON tf."family_id" = p."family_id"
),                                               /* 4. helper list of publication numbers in target families */
target_pub_numbers AS (
    SELECT DISTINCT 
        "publication_number",
        "family_id" AS target_family_id
    FROM target_pubs
),                                               /* 5. families that the target family cites (backward) */
cited_families AS (
    SELECT DISTINCT
        tp."family_id"                     AS target_family_id,
        cited_pub."family_id"              AS cited_family_id
    FROM target_pubs tp,
         LATERAL FLATTEN(input => tp."citation") c
         JOIN PATENTS_GOOGLE.PATENTS_GOOGLE.PUBLICATIONS cited_pub
              ON cited_pub."publication_number" = c.value:"publication_number"::string
),                                               /* 6. families that cite the target family (forward) */
citing_families AS (
    SELECT DISTINCT
        tp.target_family_id,               /* our target family   */
        citing_pub."family_id"  AS citing_family_id  /* family that cites it */
    FROM PATENTS_GOOGLE.PATENTS_GOOGLE.PUBLICATIONS citing_pub,
         LATERAL FLATTEN(input => citing_pub."citation") c2
         JOIN target_pub_numbers tp
              ON tp."publication_number" = c2.value:"publication_number"::string
),                                               /* 7. CPC codes for each target family */
family_cpc AS (
    SELECT
        tp."family_id",
        fc.value:"code"::string AS cpc_code
    FROM target_pubs tp,
         LATERAL FLATTEN(input => tp."cpc") fc
),                                               /* 8. IPC codes for each target family */
family_ipc AS (
    SELECT
        tp."family_id",
        fi.value:"code"::string AS ipc_code
    FROM target_pubs tp,
         LATERAL FLATTEN(input => tp."ipc") fi
)
SELECT
      tf."family_id"                                                               AS "FAMILY_ID",
      tf.earliest_pub_date                                                         AS "EARLIEST_PUBLICATION_DATE",

      LISTAGG(DISTINCT tp."publication_number", ', ')
            WITHIN GROUP (ORDER BY tp."publication_number")                        AS "PUBLICATION_NUMBERS",

      LISTAGG(DISTINCT tp."country_code", ', ')
            WITHIN GROUP (ORDER BY tp."country_code")                              AS "COUNTRY_CODES",

      LISTAGG(DISTINCT fc.cpc_code, ', ')
            WITHIN GROUP (ORDER BY fc.cpc_code)                                    AS "CPC_CODES",

      LISTAGG(DISTINCT fi.ipc_code, ', ')
            WITHIN GROUP (ORDER BY fi.ipc_code)                                    AS "IPC_CODES",

      LISTAGG(DISTINCT cf.citing_family_id, ', ')
            WITHIN GROUP (ORDER BY cf.citing_family_id)                            AS "CITING_FAMILIES",

      LISTAGG(DISTINCT cdf.cited_family_id, ', ')
            WITHIN GROUP (ORDER BY cdf.cited_family_id)                            AS "CITED_FAMILIES"

FROM          target_families  tf
LEFT JOIN     target_pubs      tp   ON tp."family_id" = tf."family_id"
LEFT JOIN     family_cpc       fc   ON fc."family_id" = tf."family_id"
LEFT JOIN     family_ipc       fi   ON fi."family_id" = tf."family_id"
LEFT JOIN     citing_families  cf   ON cf.target_family_id  = tf."family_id"
LEFT JOIN     cited_families   cdf  ON cdf.target_family_id = tf."family_id"

GROUP BY tf."family_id", tf.earliest_pub_date
ORDER BY tf."family_id";