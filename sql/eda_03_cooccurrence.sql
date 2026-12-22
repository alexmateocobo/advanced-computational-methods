-- EDA 3  Codes that co-occur with G06N3/0475 (generative networks), at family level
-- lift = P(code | family has G06N3/0475) / P(code); high lift = code characteristic of the core set.
-- Caution: G06N3/0475 exists only from CPC 2023.01, so the core set is small and skewed to recent years.
WITH fam_codes AS (                       -- distinct codes per family (union over members)
  SELECT DISTINCT
    IF(IFNULL(family_id, '-1') IN ('-1', ''), CONCAT('pub:', publication_number), family_id) AS fam_key,
    code
  FROM `advanced-computational-methods.genai.eda_slim`, UNNEST(cpc_codes) AS code
),
core AS (SELECT DISTINCT fam_key FROM fam_codes WHERE code = 'G06N3/0475'),
tot AS (
  SELECT (SELECT COUNT(DISTINCT fam_key) FROM fam_codes) AS n_all,
         (SELECT COUNT(*) FROM core) AS n_core
),
lv AS (
  SELECT fam_key, 'main_group' AS level, REGEXP_EXTRACT(code, r'^([A-Z]\d{2}[A-Z]\d+)/') AS cpc FROM fam_codes
  UNION ALL
  SELECT fam_key, 'symbol', code FROM fam_codes WHERE code != 'G06N3/0475'
),
dedup AS (SELECT DISTINCT fam_key, level, cpc FROM lv WHERE cpc IS NOT NULL),
counts AS (
  SELECT d.level, d.cpc,
         COUNT(*) AS n_families,
         COUNTIF(d.fam_key IN (SELECT fam_key FROM core)) AS n_with_core
  FROM dedup AS d
  GROUP BY d.level, d.cpc
)
SELECT
  c.level, c.cpc, c.n_families, c.n_with_core,
  ROUND(100 * c.n_with_core / t.n_core, 2)                               AS pct_of_core,
  ROUND((c.n_with_core / t.n_core) / (c.n_families / t.n_all), 1)        AS lift,
  t.n_core, t.n_all
FROM counts AS c CROSS JOIN tot AS t
WHERE c.n_with_core >= 3
ORDER BY c.level, c.n_with_core DESC;
