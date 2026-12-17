-- Dataset do Superset: ACURACIA_OBITO_PRENATAL
-- Banco: Esus (datalake_demo) | Linha de cuidado: Pré-Natal
-- Arquivo extraído do dashboard_diana.zip. Cole em Datasets > (dataset) > Edit > SQL.

-- Acurácia · Pré-Natal
-- Regra: Consultas após a data de óbito
--
-- Mede a proporção de consultas de pré-natal registradas após a data de
-- óbito da cidadã. Consultas posteriores ao óbito são consideradas
-- inconsistentes.
--
-- Universo avaliado: consultas (tp_atend_prof = 8) de cidadãs com cadastro
-- ativo e prontuário com registro em tb_pre_natal. O numerador (consultas
-- após o óbito) é um subconjunto desse mesmo universo.
--
-- Estrutura:
--   consultas   -> consultas de pré-natal (cidadãs ativas), com a data do
--                  óbito e a data da consulta
--   resumo      -> total de consultas e consultas após o óbito, por município
--   municipios  -> lista de municípios avaliados
-- Resultado: uma linha por município.

WITH consultas AS (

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

resumo AS (

    -- Total avaliado e registros inconsistentes (consulta posterior ao óbito)
    SELECT
        municipio,
        COUNT(*) AS total,
        COUNT(*) FILTER (
            WHERE dt_obito IS NOT NULL
              AND dt_obito + INTERVAL '1 day' < dt_inicio
        ) AS inconsistentes
    FROM consultas
    GROUP BY municipio
),

-- Municípios avaliados: garante uma linha por município no resultado
municipios AS (

    SELECT 'Campinorte' AS municipio
    UNION ALL SELECT 'Nilo Peçanha'
    UNION ALL SELECT 'São Salvador do Tocantins'
    UNION ALL SELECT 'Florestópolis'
)

SELECT
    'Pré Natal'                               AS linha_cuidado,
    m.municipio                               AS municipio,
    'Consultas após data de óbito'            AS "Regra de Acurácia",
    COALESCE(r.inconsistentes, 0)             AS "Registros Inconsistentes",
    COALESCE(r.total, 0)                      AS "Total de Registros",

    -- Acurácia (%) = (1 - consultas após óbito / total de consultas) * 100
    COALESCE(ROUND(
        (1 - r.inconsistentes::NUMERIC / NULLIF(r.total, 0)) * 100, 2
    ), 0)                                     AS "Acurácia (%)",

    -- Peso da regra na média de acurácia: 1 quando há registros avaliados;
    -- 0 quando o município não possui registros (não entra na média)
    CASE WHEN COALESCE(r.total, 0) = 0
         THEN 0
         ELSE 1
    END AS "Peso"
FROM municipios m
LEFT JOIN resumo r ON r.municipio = m.municipio
ORDER BY m.municipio
