-- EDA 9  Coverage of the origin: share of families whose first-filing office resolves to a country, per priority year
-- Region = office of the family's FIRST FILING (earliest priority claim), a proxy for where the invention originates.
-- Family origin = most frequent origin among its members, preferring national offices over EP and WO.
-- EPO / PCT = first filing at the European Patent Office or as a PCT application (origin not resolved to a country).
-- pct_national = origin is a national office; pct_epo / pct_pct = unresolved; pct_from_claim = derived from a priority claim.
WITH fam AS (
  SELECT
    IF(IFNULL(family_id, '-1') IN ('-1', ''), CONCAT('pub:', publication_number), family_id) AS fam_key,
    DIV(MIN(priority_date), 10000) AS prio_year,
    ARRAY_AGG(origin_office) AS origins,
    LOGICAL_OR(from_claim) AS from_claim
  FROM `advanced-computational-methods.genai.eda_slim_geo`
  GROUP BY fam_key
),
o AS (
  SELECT prio_year, from_claim,
    (SELECT x FROM UNNEST(origins) AS x GROUP BY x ORDER BY x IN ('WO', 'EP'), COUNT(*) DESC LIMIT 1) AS origin
  FROM fam
)
SELECT
  prio_year, COUNT(*) AS n_families,
  ROUND(100 * COUNTIF(origin NOT IN ('EP', 'WO')) / COUNT(*), 1) AS pct_national,
  ROUND(100 * COUNTIF(origin = 'EP') / COUNT(*), 1)              AS pct_epo,
  ROUND(100 * COUNTIF(origin = 'WO') / COUNT(*), 1)              AS pct_pct,
  ROUND(100 * COUNTIF(from_claim) / COUNT(*), 1)                 AS pct_from_claim
FROM o
WHERE prio_year BETWEEN 2010 AND 2025
GROUP BY prio_year
ORDER BY prio_year;
