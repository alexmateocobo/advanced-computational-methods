-- EDA 6  Families per priority year and region of first filing
-- Region = office of the family's FIRST FILING (earliest priority claim), a proxy for where the invention originates.
-- Family origin = most frequent origin among its members, preferring national offices over EP and WO.
-- EPO / PCT = first filing at the European Patent Office or as a PCT application (origin not resolved to a country).
-- families_all = whole slim table (ICT-wide), g06n = any G06N code, pool = WIPO Branch B pool, core = G06N3/0475.
WITH fam AS (
  SELECT
    fam_key, prio_year, has_g06n, has_core, in_pool, subs, offices,
    (SELECT o FROM UNNEST(origins) AS o GROUP BY o ORDER BY o IN ('WO', 'EP'), COUNT(*) DESC LIMIT 1) AS origin
  FROM (
    SELECT
      IF(IFNULL(family_id, '-1') IN ('-1', ''), CONCAT('pub:', publication_number), family_id) AS fam_key,
      DIV(MIN(priority_date), 10000) AS prio_year,
      ARRAY_AGG(origin_office) AS origins,
      ARRAY_CONCAT_AGG(subclasses) AS subs,
      ARRAY_AGG(DISTINCT IF(office IN ('US', 'CN', 'EP', 'JP', 'KR', 'WO'), office, 'Other')) AS offices,
      LOGICAL_OR(has_g06n) AS has_g06n, LOGICAL_OR(has_core) AS has_core, LOGICAL_OR(in_pool) AS in_pool
    FROM `advanced-computational-methods.genai.eda_slim_geo`
    GROUP BY fam_key
  )
),
reg AS (
  SELECT f.*, COALESCE(m.region, 'Other') AS region
  FROM fam AS f LEFT JOIN `advanced-computational-methods.genai.region_map` AS m ON m.country_code = f.origin
)
SELECT
  prio_year, region,
  COUNT(*)                  AS families_all,
  COUNTIF(has_g06n)         AS families_g06n,
  COUNTIF(in_pool)          AS families_pool,
  COUNTIF(has_core)         AS families_core
FROM reg
WHERE prio_year BETWEEN 2010 AND 2025
GROUP BY prio_year, region
ORDER BY prio_year, region;
