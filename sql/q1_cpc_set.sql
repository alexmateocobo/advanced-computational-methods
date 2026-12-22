-- Q1  CPC based set (WIPO GenAI PLR 2024, Appendix A.4: Branch D plus the Branch B classification pool)
CREATE SCHEMA IF NOT EXISTS `advanced-computational-methods.genai` OPTIONS (location = 'US');

CREATE OR REPLACE TABLE `advanced-computational-methods.genai.q1_cpc_set` AS
SELECT
  p.publication_number,
  p.family_id,
  p.country_code,
  p.priority_date,
  -- Branch D: G06N3/0475 "Generative networks" (CPC 2023.01 onwards)
  EXISTS (SELECT 1 FROM UNNEST(p.cpc) c WHERE c.code = 'G06N3/0475') AS cpc_genai_core,
  -- Branch B classification group, each symbol read hierarchically (symbol plus its subgroups)
  EXISTS (
    SELECT 1 FROM UNNEST(p.cpc) c
    WHERE REGEXP_CONTAINS(c.code,
      r'^(G06F18/214|G06F40/2|G06F40/[45]|G06N3/(0[2-9]|10)|G06N20/|G06Q10/04|G06T2207/20|G06V10/[78]|G10L13/|G16H30/40|H04L51/02)')
  ) AS cpc_wipo_pool
FROM `patents-public-data.patents.publications` AS p
WHERE p.application_kind != 'U'          -- WIPO counts patents, not utility models
  AND EXISTS (
    SELECT 1 FROM UNNEST(p.cpc) c
    WHERE REGEXP_CONTAINS(c.code,
      r'^(G06F18/214|G06F40/2|G06F40/[45]|G06N3/(0[2-9]|10)|G06N20/|G06Q10/04|G06T2207/20|G06V10/[78]|G10L13/|G16H30/40|H04L51/02)')
  );

-- Check: families per priority year, core code versus the whole pool
SELECT
  DIV(priority_date, 10000) AS prio_year,
  COUNT(DISTINCT IF(cpc_genai_core, family_id, NULL)) AS families_g06n3_0475,
  COUNT(DISTINCT family_id)                           AS families_wipo_pool
FROM `advanced-computational-methods.genai.q1_cpc_set`
WHERE priority_date > 0 AND family_id != '-1'
GROUP BY prio_year
HAVING prio_year BETWEEN 2014 AND 2025
ORDER BY prio_year;
