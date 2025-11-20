WITH RECURSIVE
/* 1. Break every 4-5 letter word into its individual characters */
split(word, ch, rest) AS (
    SELECT
        words AS word,
        substr(words,1,1)      AS ch,
        substr(words,2)        AS rest
    FROM word_list
    WHERE length(words) BETWEEN 4 AND 5

    UNION ALL
    SELECT
        word,
        substr(rest,1,1),
        substr(rest,2)
    FROM split
    WHERE length(rest) > 0
),

/* 2. Build a canonical “signature” = letters sorted alphabetically */
signatures AS (
    SELECT
        word,
        group_concat(ch,'') AS signature
    FROM (
        SELECT word, ch
        FROM split
        ORDER BY word, ch       -- ensures letters are concatenated in alpha order
    )
    GROUP BY word
),

/* 3. Count how many words share each signature (i.e., are anagrams) */
signature_counts AS (
    SELECT
        signature,
        COUNT(*) AS anagram_count
    FROM signatures
    GROUP BY signature
    HAVING COUNT(*) > 1         -- keep only signatures that have ≥2 words
),

/* 4. Keep only 4–5 letter words starting with 'r' that belong to an anagram set */
qualified AS (
    SELECT
        s.word,
        sc.anagram_count
    FROM signatures AS s
    JOIN signature_counts AS sc USING (signature)
    WHERE length(s.word) BETWEEN 4 AND 5
      AND substr(s.word,1,1) = 'r'
)

/* 5. Return the first 10 such words alphabetically with their anagram counts */
SELECT
    word,
    anagram_count
FROM qualified
ORDER BY word
LIMIT 10;