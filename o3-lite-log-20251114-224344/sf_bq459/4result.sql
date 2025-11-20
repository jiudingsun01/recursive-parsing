/* ------------------------------------------------------------------
   TOP-10 NATURE ARTICLES MOST SIMILAR TO A QUERY (Snowflake SQL)
   ‑ to meet the 180-second limit we
        • analyse only the first 20 000 characters of each body
        • keep the first 300 (non-stop-word) tokens of every body
        • work with DISTINCT tokens per article
------------------------------------------------------------------*/
WITH
/* ---------------- 1. stop-word list ---------------------------- */
stopwords(word) AS (
    SELECT column1 FROM VALUES
    ('a'),('about'),('above'),('after'),('again'),('against'),('ain'),
    ('all'),('am'),('an'),('and'),('any'),('are'),('aren'),('arent'),
    ('as'),('at'),('be'),('because'),('been'),('before'),('being'),
    ('below'),('between'),('both'),('but'),('by'),('can'),('couldn'),
    ('couldnt'),('d'),('did'),('didn'),('didnt'),('do'),('does'),
    ('doesn'),('doesnt'),('doing'),('don'),('dont'),('down'),('during'),
    ('each'),('few'),('for'),('from'),('further'),('had'),('hadn'),
    ('hadnt'),('has'),('hasn'),('hasnt'),('have'),('haven'),('havent'),
    ('having'),('he'),('her'),('here'),('hers'),('herself'),('him'),
    ('himself'),('his'),('how'),('i'),('if'),('in'),('into'),('is'),
    ('isn'),('isnt'),('it'),('its'),('itself'),('just'),('ll'),('m'),
    ('ma'),('me'),('mightn'),('mightnt'),('more'),('most'),('mustn'),
    ('mustnt'),('my'),('myself'),('needn'),('neednt'),('no'),('nor'),
    ('not'),('now'),('o'),('of'),('off'),('on'),('once'),('only'),
    ('or'),('other'),('our'),('ours'),('ourselves'),('out'),('over'),
    ('own'),('re'),('s'),('same'),('shan'),('shant'),('she'),('shes'),
    ('should'),('shouldn'),('shouldnt'),('shouldve'),('so'),('some'),
    ('such'),('t'),('than'),('that'),('thatll'),('the'),('their'),
    ('theirs'),('them'),('themselves'),('then'),('there'),('these'),
    ('they'),('this'),('those'),('through'),('to'),('too'),('under'),
    ('until'),('up'),('ve'),('very'),('was'),('wasn'),('wasnt'),('we'),
    ('were'),('weren'),('werent'),('what'),('when'),('where'),('which'),
    ('while'),('who'),('whom'),('why'),('will'),('with'),('won'),
    ('wont'),('wouldn'),('wouldnt'),('y'),('you'),('youd'),('youll'),
    ('your'),('youre'),('yours'),('yourself'),('yourselves'),('youve')
),

/* ---------------- 2. tokens & counts per article --------------- */
article_tokens AS (
    SELECT   n."id",
             LOWER(f.value::string) AS token,
             ROW_NUMBER() OVER (PARTITION BY n."id" ORDER BY f.index) AS seq
    FROM WORD_VECTORS_US.WORD_VECTORS_US.NATURE n,
         LATERAL FLATTEN(
                 INPUT => SPLIT(
                     REGEXP_REPLACE(SUBSTR(n."body",1,20000), '[^A-Za-z0-9]+',' '),
                     ' ')
             ) f
),
article_token_counts AS (
    SELECT  at."id",
            at.token,
            COUNT(*) AS cnt
    FROM article_tokens at
    LEFT JOIN stopwords s ON at.token = s.word
    WHERE at.seq <= 300             -- first 300 tokens only
      AND s.word IS NULL            -- remove stop-words
      AND at.token <> ''            -- non-empty
    GROUP BY at."id", at.token
),

/* ---------------- 3. map tokens to weighted GloVe vectors ------- */
token_vectors AS (
    SELECT  atc."id",
            gv."vector"                                   AS vec,
            atc.cnt / POWER(wf."frequency", 0.4)          AS weight
    FROM article_token_counts atc
    JOIN WORD_VECTORS_US.WORD_VECTORS_US.GLOVE_VECTORS gv
         ON gv."word" = atc.token
    JOIN WORD_VECTORS_US.WORD_VECTORS_US.WORD_FREQUENCIES wf
         ON wf."word" = atc.token
),

/* ---------------- 4. summed (unnormalised) article vectors ----- */
article_components AS (
    SELECT  tv."id",
            fv.index                            AS dim,
            SUM(fv.value::float * tv.weight)    AS comp
    FROM token_vectors tv,
         LATERAL FLATTEN(INPUT => tv.vec) fv
    GROUP BY tv."id", fv.index
),
article_norms AS (
    SELECT  "id", SQRT(SUM(POWER(comp,2))) AS norm
    FROM article_components
    GROUP BY "id"
),

/* ---------------- 5. process the query phrase ------------------ */
query_raw_tokens AS (
    SELECT LOWER(f.value::string) AS token,
           ROW_NUMBER() OVER (ORDER BY f.index) AS seq
    FROM LATERAL FLATTEN(
           INPUT => SPLIT(
               REGEXP_REPLACE(
                 'Epigenetics and cerebral organoids: promising directions in autism spectrum disorders',
                 '[^A-Za-z0-9]+',' '),
               ' ')
         ) f
),
query_token_counts AS (
    SELECT  token,
            COUNT(*) AS cnt
    FROM query_raw_tokens qt
    LEFT JOIN stopwords s ON qt.token = s.word
    WHERE s.word IS NULL
      AND qt.token <> ''
    GROUP BY token
),
query_vectors AS (
    SELECT  gv."vector"                              AS vec,
            qtc.cnt / POWER(wf."frequency", 0.4)     AS weight
    FROM query_token_counts qtc
    JOIN WORD_VECTORS_US.WORD_VECTORS_US.GLOVE_VECTORS gv
         ON gv."word" = qtc.token
    JOIN WORD_VECTORS_US.WORD_VECTORS_US.WORD_FREQUENCIES wf
         ON wf."word" = qtc.token
),
query_components AS (
    SELECT  fv.index                     AS dim,
            SUM(fv.value::float * qv.weight) AS comp
    FROM query_vectors qv,
         LATERAL FLATTEN(INPUT => qv.vec) fv
    GROUP BY fv.index
),
query_norm AS (
    SELECT SQRT(SUM(POWER(comp,2))) AS norm FROM query_components
),

/* ---------------- 6. cosine similarities ----------------------- */
similarities AS (
    SELECT  ac."id",
            SUM(ac.comp * qc.comp) / (an.norm * qn.norm) AS similarity
    FROM article_components ac
    JOIN query_components  qc ON ac.dim = qc.dim
    JOIN article_norms     an ON an."id" = ac."id"
    CROSS JOIN query_norm  qn
    GROUP BY ac."id", an.norm, qn.norm
)

/* ---------------- 7. top-10 articles --------------------------- */
SELECT  s."id",
        n."date",
        n."title",
        ROUND(s.similarity, 4) AS similarity
FROM    similarities s
JOIN    WORD_VECTORS_US.WORD_VECTORS_US.NATURE n
        ON n."id" = s."id"
ORDER BY similarity DESC
LIMIT 10;