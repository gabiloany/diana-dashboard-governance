-- Dataset do Superset: MEDIA_GERAL_ACURACIA_PRENATAL
-- Banco: Esus (datalake_demo) | Linha de cuidado: Pré-Natal
-- Arquivo extraído do dashboard_diana.zip. Cole em Datasets > (dataset) > Edit > SQL.

-- Acurácia Geral · Big Number · Pré-Natal
-- Média simples das acurácias de cada regra, por município.
-- Regras: (1) Pressões arteriais inconsistentes (limiar estrito > 250)  (2) Consultas após data de óbito

WITH municipios AS (

    SELECT 'Campinorte' AS municipio
    UNION ALL SELECT 'Nilo Peçanha'
    UNION ALL SELECT 'São Salvador do Tocantins'
    UNION ALL SELECT 'Florestópolis'
),

-- Regra 1: Pressões arteriais inconsistentes
pn_pressao_base AS (

    SELECT 'Campinorte' AS municipio,
        CASE
            WHEN m.nu_medicao_pressao_arterial ~ '^\d+/\d+$'
            THEN SPLIT_PART(m.nu_medicao_pressao_arterial, '/', 1)::INTEGER
        END AS sistolica,
        CASE
            WHEN m.nu_medicao_pressao_arterial ~ '^\d+/\d+$'
            THEN SPLIT_PART(m.nu_medicao_pressao_arterial, '/', 2)::INTEGER
        END AS diastolica
    FROM campinorte.tb_medicao m
    JOIN campinorte.tb_atend_prof ap
        ON m.co_atend_prof = ap.co_seq_atend_prof
    WHERE m.nu_medicao_pressao_arterial IS NOT NULL
      AND ap.tp_atend_prof = 8

    UNION ALL

    SELECT 'Florestópolis' AS municipio,
        CASE
            WHEN m.nu_medicao_pressao_arterial ~ '^\d+/\d+$'
            THEN SPLIT_PART(m.nu_medicao_pressao_arterial, '/', 1)::INTEGER
        END AS sistolica,
        CASE
            WHEN m.nu_medicao_pressao_arterial ~ '^\d+/\d+$'
            THEN SPLIT_PART(m.nu_medicao_pressao_arterial, '/', 2)::INTEGER
        END AS diastolica
    FROM florestopolis.tb_medicao m
    JOIN florestopolis.tb_atend_prof ap
        ON m.co_atend_prof = ap.co_seq_atend_prof
    WHERE m.nu_medicao_pressao_arterial IS NOT NULL
      AND ap.tp_atend_prof = 8

    UNION ALL

    SELECT 'Nilo Peçanha' AS municipio,
        CASE
            WHEN m.nu_medicao_pressao_arterial ~ '^\d+/\d+$'
            THEN SPLIT_PART(m.nu_medicao_pressao_arterial, '/', 1)::INTEGER
        END AS sistolica,
        CASE
            WHEN m.nu_medicao_pressao_arterial ~ '^\d+/\d+$'
            THEN SPLIT_PART(m.nu_medicao_pressao_arterial, '/', 2)::INTEGER
        END AS diastolica
    FROM nilo_pecanha.tb_medicao m
    JOIN nilo_pecanha.tb_atend_prof ap
        ON m.co_atend_prof = ap.co_seq_atend_prof
    WHERE m.nu_medicao_pressao_arterial IS NOT NULL
      AND ap.tp_atend_prof = 8

    UNION ALL

    SELECT 'São Salvador do Tocantins' AS municipio,
        CASE
            WHEN m.nu_medicao_pressao_arterial ~ '^\d+/\d+$'
            THEN SPLIT_PART(m.nu_medicao_pressao_arterial, '/', 1)::INTEGER
        END AS sistolica,
        CASE
            WHEN m.nu_medicao_pressao_arterial ~ '^\d+/\d+$'
            THEN SPLIT_PART(m.nu_medicao_pressao_arterial, '/', 2)::INTEGER
        END AS diastolica
    FROM sao_salvador_to.tb_medicao m
    JOIN sao_salvador_to.tb_atend_prof ap
        ON m.co_atend_prof = ap.co_seq_atend_prof
    WHERE m.nu_medicao_pressao_arterial IS NOT NULL
      AND ap.tp_atend_prof = 8
),

pn_pressao AS (

    SELECT
        municipio,
        COUNT(*) AS total_registros,
        COUNT(*) FILTER (
            WHERE COALESCE(
                sistolica > 250
                OR sistolica IS NULL
                OR diastolica > 250
                OR diastolica IS NULL
                OR sistolica <= diastolica,
                TRUE
            )
        ) AS qtd_inconsistente
    FROM pn_pressao_base
    GROUP BY municipio
),

-- Regra 2: Consultas após data de óbito
-- Universo: consultas de pré-natal (tp_atend_prof = 8) de cadastros ativos
-- com registro em tb_pre_natal. Numerador e denominador saem do mesmo
-- conjunto (CTE consultas), igual a ACURACIA_OBITO_PRENATAL.
consultas AS (

    SELECT 'Campinorte' AS municipio, c.dt_obito, ap.dt_inicio
    FROM campinorte.tb_cidadao c
    JOIN campinorte.tb_prontuario p
        ON c.co_seq_cidadao = p.co_cidadao
    JOIN campinorte.tb_atend a
        ON p.co_seq_prontuario = a.co_prontuario
    JOIN campinorte.tb_atend_prof ap
        ON a.co_seq_atend = ap.co_atend
    WHERE ap.tp_atend_prof = 8
      AND c.st_ativo = 1
      AND EXISTS (
          SELECT 1
          FROM campinorte.tb_pre_natal pn
          WHERE pn.co_prontuario = p.co_seq_prontuario
      )

    UNION ALL

    SELECT 'Nilo Peçanha', c.dt_obito, ap.dt_inicio
    FROM nilo_pecanha.tb_cidadao c
    JOIN nilo_pecanha.tb_prontuario p
        ON c.co_seq_cidadao = p.co_cidadao
    JOIN nilo_pecanha.tb_atend a
        ON p.co_seq_prontuario = a.co_prontuario
    JOIN nilo_pecanha.tb_atend_prof ap
        ON a.co_seq_atend = ap.co_atend
    WHERE ap.tp_atend_prof = 8
      AND c.st_ativo = 1
      AND EXISTS (
          SELECT 1
          FROM nilo_pecanha.tb_pre_natal pn
          WHERE pn.co_prontuario = p.co_seq_prontuario
      )

    UNION ALL

    SELECT 'Florestópolis', c.dt_obito, ap.dt_inicio
    FROM florestopolis.tb_cidadao c
    JOIN florestopolis.tb_prontuario p
        ON c.co_seq_cidadao = p.co_cidadao
    JOIN florestopolis.tb_atend a
        ON p.co_seq_prontuario = a.co_prontuario
    JOIN florestopolis.tb_atend_prof ap
        ON a.co_seq_atend = ap.co_atend
    WHERE ap.tp_atend_prof = 8
      AND c.st_ativo = 1
      AND EXISTS (
          SELECT 1
          FROM florestopolis.tb_pre_natal pn
          WHERE pn.co_prontuario = p.co_seq_prontuario
      )

    UNION ALL

    SELECT 'São Salvador do Tocantins', c.dt_obito, ap.dt_inicio
    FROM sao_salvador_to.tb_cidadao c
    JOIN sao_salvador_to.tb_prontuario p
        ON c.co_seq_cidadao = p.co_cidadao
    JOIN sao_salvador_to.tb_atend a
        ON p.co_seq_prontuario = a.co_prontuario
    JOIN sao_salvador_to.tb_atend_prof ap
        ON a.co_seq_atend = ap.co_atend
    WHERE ap.tp_atend_prof = 8
      AND c.st_ativo = 1
      AND EXISTS (
          SELECT 1
          FROM sao_salvador_to.tb_pre_natal pn
          WHERE pn.co_prontuario = p.co_seq_prontuario
      )
),

pn_consultas_obito AS (

    SELECT
        municipio,
        COUNT(*) AS total_registros,
        COUNT(*) FILTER (
            WHERE dt_obito IS NOT NULL
              AND dt_obito + INTERVAL '1 day' < dt_inicio
        ) AS qtd_inconsistente
    FROM consultas
    GROUP BY municipio
),

-- Unificação: uma linha por município x regra
base_pre_natal AS (

    SELECT m.municipio,
           'Pressões arteriais inconsistentes' AS regra_acuracia,
           COALESCE(p.total_registros, 0)      AS total_registros,
           COALESCE(p.qtd_inconsistente, 0)    AS qtd_inconsistente
    FROM municipios m
    LEFT JOIN pn_pressao p
      ON p.municipio = m.municipio

    UNION ALL

    SELECT m.municipio,
           'Consultas após data de óbito',
           COALESCE(o.total_registros, 0),
           COALESCE(o.qtd_inconsistente, 0)
    FROM municipios m
    LEFT JOIN pn_consultas_obito o
      ON o.municipio = m.municipio
),

por_regra_pre_natal AS (

    SELECT
        municipio,
        regra_acuracia,
        100.0 * (SUM(total_registros) - SUM(qtd_inconsistente))
              / NULLIF(SUM(total_registros), 0) AS acuracia
    FROM base_pre_natal
    GROUP BY municipio, regra_acuracia
)

-- RESULTADO · média simples das regras, por município
SELECT
    'Pré Natal'                               AS linha_cuidado,
    municipio,
    ROUND(AVG(acuracia) / 100, 4)             AS "Acurácia Geral (%)"
FROM por_regra_pre_natal
GROUP BY municipio
ORDER BY municipio;
