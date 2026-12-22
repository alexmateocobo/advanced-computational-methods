-- EDA 8  Where each region's families are published: region of first filing x publishing office
-- Region = office of the family's FIRST FILING (earliest priority claim), a proxy for where the invention originates.
-- Family origin = most frequent origin among its members, preferring national offices over EP and WO.
-- EPO / PCT = first filing at the European Patent Office or as a PCT application (origin not resolved to a country).
-- Office groups: US, CN, EP, JP, KR, WO (PCT), other. A family counts in every office where it is published (offices overlap).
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
),
fam_p AS (
  SELECT region, offices, IF(prio_year <= 2019, '2010-2019', '2020-2025') AS period
  FROM reg WHERE prio_year BETWEEN 2010 AND 2025
)
SELECT period, region, office, COUNT(*) AS families
FROM fam_p, UNNEST(offices) AS office
GROUP BY period, region, office
UNION ALL
SELECT period, region, 'ALL' AS office, COUNT(*) FROM fam_p GROUP BY period, region
ORDER BY period, region, office;
