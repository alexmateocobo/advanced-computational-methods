-- Main figure: GenAI families per priority year under different definitions (aggregate output only, no table stored)
-- Same rules as q2_cpc_keyword_set.sql (WIPO GenAI PLR 2024, Appendix A.4); text = English title + abstract.
-- Definitions (overlapping, family level: a family counts if ANY member publication meets it):
--   core_only      Branch D           G06N3/0475 alone
--   pool_alone     CPC pool           any Branch B classification symbol, no keyword needed
--   pool_and_kw    Branch B           pool AND broader phrase list
--   kw_alone       Branches A or C    keywords only, no CPC needed
--   wipo_total     Branches A,B,C,D   union (reference line)
WITH pubs AS (
  SELECT
    p.publication_number,
    p.family_id,
    p.priority_date,
    CONCAT(
      IFNULL((SELECT STRING_AGG(t.text, ' ') FROM UNNEST(p.title_localized) t WHERE t.language = 'en'), ''), ' ',
      IFNULL((SELECT STRING_AGG(a.text, ' ') FROM UNNEST(p.abstract_localized) a WHERE a.language = 'en'), '')
    ) AS ta_raw,
    EXISTS (SELECT 1 FROM UNNEST(p.cpc) c WHERE c.code = 'G06N3/0475') AS cpc_core,
    EXISTS (
      SELECT 1 FROM UNNEST(p.cpc) c
      WHERE REGEXP_CONTAINS(c.code,
        r'^(G06F18/214|G06F40/2|G06F40/[45]|G06N3/(0[2-9]|10)|G06N20/|G06Q10/04|G06T2207/20|G06V10/[78]|G10L13/|G16H30/40|H04L51/02)')
    ) AS cpc_pool
  FROM `patents-public-data.patents.publications` AS p
  WHERE p.application_kind != 'U'
    AND p.priority_date >= 20100101
),
txt AS (
  SELECT *, LOWER(ta_raw) AS ta FROM pubs
),
flagged AS (
  SELECT
    publication_number, family_id, priority_date, cpc_pool,
    REGEXP_CONTAINS(ta,
      r'generative\w*\W+(?:\w+\W+){0,3}(?:ai\b|artificial\W+intel|adversarial)|\b(?:ai|artificial\W+intelligence|adversarial)\W+(?:\w+\W+){0,3}generative|generative\W+pre\W?trained\W+(?:\w+\W+){0,3}(?:language\W+model|transformer)|chat\W?gpt|variational\W+auto\W?encoder|generative\W+adversarial\W+network|diffusion\W+probabilistic\W+model|auto\W?regressiv\w*\W+model'
    ) AS branch_a,
    cpc_pool AND (
      REGEXP_CONTAINS(ta,
        r'generative\w*\W+(?:\w+\W+){0,3}(?:ai\b|artificial\W+intel|adversarial)|generative\W+pre\W?trained|chat\W?gpt|\bgenai\b|\bvaes?\b|\bgpt\W?[34]|variational\W+(?:\w+\W+){0,3}auto\W?encoder|generative\W+adversarial\W+network|diffusion\W+probabilistic\W+model|diffusional\W+network|generative\W+latent\W+optimi[sz]ation|neural\W+radiance\W+field|auto\W?regressiv\w*\W+(?:\w+\W+){0,3}model|(?:denoising|video|models|stable)\W+(?:\w+\W+){0,3}diffusion\w*\W+model')
      OR REGEXP_CONTAINS(ta_raw, r'\bGANs?\b')
    ) AS branch_b,
    REGEXP_CONTAINS(ta,
      r'\b(?:image|text|video|speech|3d\W+model|gene\W+sequenc|design|(?:program|computer|software)\w*\W+code|music|scene|molecul|synthetic\W+data|word\W+sequenc)\w*\W+(?:\w+\W+){0,5}generat|\bgenerat\w*\W+(?:\w+\W+){0,5}(?:image|text|video|speech|3d\W+model|gene\W+sequenc|design|(?:program|computer|software)\w*\W+code|music|scene|molecul|synthetic\W+data|word\W+sequenc)|generative\w*\W+(?:\w+\W+){0,3}model')
    AND (
      REGEXP_CONTAINS(ta,
        r'transformer|auto\W?encoder|\bllms?\b|large\W+language\W+model|generat\w*\W+adversarial\W+network|auto\W?regressiv\w*\W+model|diffusion\W+probabilistic\W+model')
      OR REGEXP_CONTAINS(ta_raw, r'\bGANs?\b')
    ) AS branch_c,
    cpc_core AS branch_d
  FROM txt
),
fam AS (
  SELECT
    IF(IFNULL(family_id, '-1') IN ('-1', ''), CONCAT('pub:', publication_number), family_id) AS fam_key,
    DIV(MIN(NULLIF(priority_date, 0)), 10000) AS prio_year,
    LOGICAL_OR(branch_d)              AS core_only,
    LOGICAL_OR(cpc_pool)              AS pool_alone,
    LOGICAL_OR(branch_b)              AS pool_and_kw,
    LOGICAL_OR(branch_a OR branch_c)  AS kw_alone,
    LOGICAL_OR(branch_a OR branch_b OR branch_c OR branch_d) AS wipo_total
  FROM flagged
  WHERE branch_a OR branch_b OR branch_c OR branch_d OR cpc_pool
  GROUP BY fam_key
)
SELECT
  prio_year,
  COUNTIF(core_only)   AS core_only,
  COUNTIF(pool_alone)  AS pool_alone,
  COUNTIF(pool_and_kw) AS pool_and_kw,
  COUNTIF(kw_alone)    AS kw_alone,
  COUNTIF(wipo_total)  AS wipo_total
FROM fam
WHERE prio_year BETWEEN 2010 AND 2025
GROUP BY prio_year
ORDER BY prio_year;
