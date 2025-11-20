/*-----------------------------------------------------------------------------
   Build article-level vectors and retrieve the 10 papers that are most similar
   to the reference article 8a78ef2d-d5f7-4d2d-9b47-5adb25cbd373.
   A few pragmatic speed-ups are applied:
     •  tokenisation is confined to the first 10 000 characters of each body
     •  words without a GloVe vector are discarded early
------------------------------------------------------------------------------*/
WITH
/*--------------------------- 1. stop-word list ------------------------------*/
stopwords(word) AS (
    SELECT column1 FROM VALUES
    ('a'),('about'),('above'),('after'),('again'),('against'),('ain'),('all'),('am'),('an'),
    ('and'),('any'),('are'),('aren'),('arent'),('as'),('at'),('be'),('because'),('been'),
    ('before'),('being'),('below'),('between'),('both'),('but'),('by'),('can'),('couldn'),
    ('couldnt'),('d'),('did'),('didn'),('didnt'),('do'),('does'),('doesn'),('doesnt'),
    ('doing'),('don'),('dont'),('down'),('during'),('each'),('few'),('for'),('from'),
    ('further'),('had'),('hadn'),('hadnt'),('has'),('hasn'),('hasnt'),('have'),('haven'),
    ('havent'),('having'),('he'),('her'),('here'),('hers'),('herself'),('him'),('himself'),
    ('his'),('how'),('i'),('if'),('in'),('into'),('is'),('isn'),('isnt'),('it'),('its'),
    ('itself'),('just'),('ll'),('m'),('ma'),('me'),('mightn'),('mightnt'),('more'),
    ('most'),('mustn'),('mustnt'),('my'),('myself'),('needn'),('neednt'),('no'),('nor'),
    ('not'),('now'),('o'),('of'),('off'),('on'),('once'),('only'),('or'),('other'),
    ('our'),('ours'),('ourselves'),('out'),('over'),('own'),('re'),('s'),('same'),('shan'),
    ('shant'),('she'),('shes'),('should'),('shouldn'),('shouldnt'),('shouldve'),('so'),
    ('some'),('such'),('t'),('than'),('that'),('thatll'),('the'),('their'),('theirs'),
    ('them'),('themselves'),('then'),('there'),('these'),('they'),('this'),('those'),
    ('through'),('to'),('too'),('under'),('until'),('up'),('ve'),('very'),('was'),
    ('wasn'),('wasnt'),('we'),('were'),('weren'),('werent'),('what'),('when'),('where'),
    ('which'),('while'),('who'),('whom'),('why'),('will'),('with'),('won'),('wont'),
    ('wouldn'),('wouldnt'),('y'),('you'),('youd'),('youll'),('your'),('youre'),('yours'),
    ('yourself'),('yourselves'),('youve')
),

/*--------------------------- 2. tokenise body -------------------------------*/
tokens AS (
    SELECT
        n."id"       AS id,
        n."date"     AS date,
        n."title"    AS title,
        LOWER(tok.value) AS word
    FROM WORD_VECTORS_US.WORD_VECTORS_US.NATURE n,
         LATERAL SPLIT_TO_TABLE(
             REGEXP_REPLACE(
                 LOWER(SUBSTR(COALESCE(n."body", ''), 1, 10000)),  -- limit text length
                 '[^a-z0-9]+', ' '
             ),
             ' '
         ) tok
    WHERE tok.value IS NOT NULL
      AND tok.value <> ''
      AND NOT EXISTS (SELECT 1 FROM stopwords s WHERE s.word = LOWER(tok.value))
),

/*---------------- 3. keep only words that have glove vectors ----------------*/
tokens_with_vec AS (
    SELECT t.*
    FROM tokens t
    INNER JOIN WORD_VECTORS_US.WORD_VECTORS_US.GLOVE_VECTORS gv
        ON gv."word" = t.word
),

/*---------------- 4. word counts per article --------------------------------*/
article_word_counts AS (
    SELECT
        id,
        date,
        title,
        word,
        COUNT(*)::FLOAT AS tf
    FROM tokens_with_vec
    GROUP BY id, date, title, word
),

/*---------------- 5. attach vectors & frequencies ---------------------------*/
word_info AS (
    SELECT
        awc.id,
        awc.date,
        awc.title,
        gv."vector"                 AS vec,
        awc.tf                      AS tf,
        wf."frequency"::FLOAT       AS corpus_freq
    FROM article_word_counts awc
    JOIN WORD_VECTORS_US.WORD_VECTORS_US.GLOVE_VECTORS gv
      ON gv."word" = awc.word
    JOIN WORD_VECTORS_US.WORD_VECTORS_US.WORD_FREQUENCIES wf
      ON wf."word" = awc.word
),

/*---------------- 6. weight each vector component ---------------------------*/
weighted_components AS (
    SELECT
        wi.id,
        wi.date,
        wi.title,
        comp.index                                     AS idx,
        (comp.value::FLOAT) * (wi.tf / POWER(wi.corpus_freq, 0.4)) AS w_val
    FROM word_info wi,
         LATERAL FLATTEN(INPUT => wi.vec) comp
),

/*---------------- 7. sum components to form article vectors -----------------*/
article_vectors AS (
    SELECT
        id,
        MAX(date)  AS date,
        MAX(title) AS title,
        idx,
        SUM(w_val) AS val
    FROM weighted_components
    GROUP BY id, idx
),

/*---------------- 8. compute vector norms -----------------------------------*/
article_norms AS (
    SELECT
        id,
        date,
        title,
        SQRT(SUM(val*val)) AS norm
    FROM article_vectors
    GROUP BY id, date, title
),

/*---------------- 9. normalise vectors --------------------------------------*/
norm_vectors AS (
    SELECT
        v.id,
        v.date,
        v.title,
        v.idx,
        CASE WHEN n.norm > 0 THEN v.val / n.norm ELSE 0 END AS n_val
    FROM article_vectors v
    JOIN article_norms n ON v.id = n.id
),

/*--------------- 10. vector of reference article ----------------------------*/
ref_vec AS (
    SELECT idx, n_val AS ref_val
    FROM norm_vectors
    WHERE id = '8a78ef2d-d5f7-4d2d-9b47-5adb25cbd373'
),

/*--------------- 11. cosine similarity --------------------------------------*/
similarity AS (
    SELECT
        nv.id,
        nv.date,
        nv.title,
        SUM(nv.n_val * rv.ref_val) AS cos_sim
    FROM norm_vectors nv
    JOIN ref_vec rv USING(idx)
    GROUP BY nv.id, nv.date, nv.title
    HAVING nv.id <> '8a78ef2d-d5f7-4d2d-9b47-5adb25cbd373'
)

/*--------------- 12. top-10 result ------------------------------------------*/
SELECT
    id,
    date,
    title,
    ROUND(cos_sim, 4) AS cosine_similarity
FROM similarity
ORDER BY cos_sim DESC
LIMIT 10;