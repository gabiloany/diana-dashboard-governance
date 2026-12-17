-- Dataset do Superset: TEMPORALIDADE_RESULTADO_EXAMES_RASTREAMENTO_CANCER_COLO_UTERO
-- Banco: Esus (datalake_demo) | Linha de cuidado: Rastreamento do Câncer do Colo do Útero
-- Arquivo extraído do dashboard_diana.zip. Cole em Datasets > (dataset) > Edit > SQL.

/* TEMPORALIDADE - RASTREAMENTO DO CÂNCER DO COLO DO ÚTERO
   Idade calculada na data de referência do exame (solicitação; se nula, realização; se nula, resultado). */

WITH base AS (

    -- ===== Campinorte =====
    SELECT 'Campinorte' AS municipio, r.dt_solicitacao, r.dt_realizacao, r.dt_resultado
    FROM campinorte.tb_exame_requisitado r
    JOIN campinorte.tb_proced p     ON p.co_seq_proced = r.co_proced
    JOIN campinorte.tb_prontuario pr ON pr.co_seq_prontuario = r.co_prontuario
    JOIN campinorte.tb_cidadao c     ON c.co_seq_cidadao = pr.co_cidadao
    WHERE p.co_proced IN ('0201020033','0203010086','0203010019','0201020076','0201020084','0202100251')
      AND c.st_ativo = 1
      AND (
            (c.no_sexo = 'FEMININO' AND (c.tp_identidade_genero <> 'MULHER_TRANS' OR c.tp_identidade_genero IS NULL))
         OR (c.no_sexo = 'MASCULINO' AND c.tp_identidade_genero = 'HOMEM_TRANS')
      )
      AND EXTRACT(YEAR FROM AGE(COALESCE(r.dt_solicitacao, r.dt_realizacao, r.dt_resultado), c.dt_nascimento)) BETWEEN 25 AND 64

    UNION ALL

    -- ===== Florestópolis =====
    SELECT 'Florestópolis', r.dt_solicitacao, r.dt_realizacao, r.dt_resultado
    FROM florestopolis.tb_exame_requisitado r
    JOIN florestopolis.tb_proced p     ON p.co_seq_proced = r.co_proced
    JOIN florestopolis.tb_prontuario pr ON pr.co_seq_prontuario = r.co_prontuario
    JOIN florestopolis.tb_cidadao c     ON c.co_seq_cidadao = pr.co_cidadao
    WHERE p.co_proced IN ('0201020033','0203010086','0203010019','0201020076','0201020084','0202100251')
      AND c.st_ativo = 1
      AND (
            (c.no_sexo = 'FEMININO' AND (c.tp_identidade_genero <> 'MULHER_TRANS' OR c.tp_identidade_genero IS NULL))
         OR (c.no_sexo = 'MASCULINO' AND c.tp_identidade_genero = 'HOMEM_TRANS')
      )
      AND EXTRACT(YEAR FROM AGE(COALESCE(r.dt_solicitacao, r.dt_realizacao, r.dt_resultado), c.dt_nascimento)) BETWEEN 25 AND 64

    UNION ALL

    -- ===== Nilo Peçanha =====
    SELECT 'Nilo Peçanha', r.dt_solicitacao, r.dt_realizacao, r.dt_resultado
    FROM nilo_pecanha.tb_exame_requisitado r
    JOIN nilo_pecanha.tb_proced p     ON p.co_seq_proced = r.co_proced
    JOIN nilo_pecanha.tb_prontuario pr ON pr.co_seq_prontuario = r.co_prontuario
    JOIN nilo_pecanha.tb_cidadao c     ON c.co_seq_cidadao = pr.co_cidadao
    WHERE p.co_proced IN ('0201020033','0203010086','0203010019','0201020076','0201020084','0202100251')
      AND c.st_ativo = 1
      AND (
            (c.no_sexo = 'FEMININO' AND (c.tp_identidade_genero <> 'MULHER_TRANS' OR c.tp_identidade_genero IS NULL))
         OR (c.no_sexo = 'MASCULINO' AND c.tp_identidade_genero = 'HOMEM_TRANS')
      )
      AND EXTRACT(YEAR FROM AGE(COALESCE(r.dt_solicitacao, r.dt_realizacao, r.dt_resultado), c.dt_nascimento)) BETWEEN 25 AND 64

    UNION ALL

    -- ===== São Salvador do Tocantins =====
    SELECT 'São Salvador do Tocantins', r.dt_solicitacao, r.dt_realizacao, r.dt_resultado
    FROM sao_salvador_to.tb_exame_requisitado r
    JOIN sao_salvador_to.tb_proced p     ON p.co_seq_proced = r.co_proced
    JOIN sao_salvador_to.tb_prontuario pr ON pr.co_seq_prontuario = r.co_prontuario
    JOIN sao_salvador_to.tb_cidadao c     ON c.co_seq_cidadao = pr.co_cidadao
    WHERE p.co_proced IN ('0201020033','0203010086','0203010019','0201020076','0201020084','0202100251')
      AND c.st_ativo = 1
      AND (
            (c.no_sexo = 'FEMININO' AND (c.tp_identidade_genero <> 'MULHER_TRANS' OR c.tp_identidade_genero IS NULL))
         OR (c.no_sexo = 'MASCULINO' AND c.tp_identidade_genero = 'HOMEM_TRANS')
      )
      AND EXTRACT(YEAR FROM AGE(COALESCE(r.dt_solicitacao, r.dt_realizacao, r.dt_resultado), c.dt_nascimento)) BETWEEN 25 AND 64
),

base_periodo AS (
    SELECT
        municipio,
        EXTRACT(YEAR FROM COALESCE(dt_solicitacao, dt_realizacao, dt_resultado))::int AS ano,
        DATE_TRUNC('quarter', COALESCE(dt_solicitacao, dt_realizacao, dt_resultado))::date AS trimestre_inicio,
        dt_solicitacao, dt_realizacao, dt_resultado
    FROM base
    WHERE COALESCE(dt_solicitacao, dt_realizacao, dt_resultado) IS NOT NULL   -- descarta exames sem nenhuma data
)

SELECT
    CASE WHEN GROUPING(trimestre_inicio) = 1 THEN 'Anual' ELSE 'Trimestral' END AS tipo_visao,
    municipio,
    ano,
    trimestre_inicio,   -- NULL nas linhas anuais
    COALESCE(trimestre_inicio, MAKE_DATE(ano, 1, 1)) AS dt_referencia,  -- eixo temporal: início do trimestre (visão trimestral) ou 1º de janeiro (visão anual)

    CASE
        WHEN GROUPING(trimestre_inicio) = 1 THEN ano::text
        ELSE CASE EXTRACT(QUARTER FROM trimestre_inicio)
                 WHEN 1 THEN 'jan-mar'
                 WHEN 2 THEN 'abr-jun'
                 WHEN 3 THEN 'jul-set'
                 WHEN 4 THEN 'out-dez'
             END
    END AS periodo,     -- trimestral: jan-mar, abr-jun, jul-set, out-dez | anual: o ano

    (COUNT(*) FILTER (WHERE dt_solicitacao IS NOT NULL))::int AS Solicitados,

    (COUNT(*) FILTER (WHERE dt_realizacao IS NOT NULL AND dt_solicitacao IS NOT NULL))::int AS Realizados,
    ROUND(100.0 * COUNT(*) FILTER (WHERE dt_realizacao IS NOT NULL AND dt_solicitacao IS NOT NULL)
        / NULLIF(COUNT(*) FILTER (WHERE dt_solicitacao IS NOT NULL), 0), 2)::float8 AS "realizados (%)",

    (COUNT(*) FILTER (WHERE dt_resultado IS NOT NULL AND dt_solicitacao IS NOT NULL))::int AS Resultados,
    ROUND(100.0 * COUNT(*) FILTER (WHERE dt_resultado IS NOT NULL AND dt_solicitacao IS NOT NULL)
        / NULLIF(COUNT(*) FILTER (WHERE dt_solicitacao IS NOT NULL), 0), 2)::float8 AS "resultados (%)",

    (COUNT(*) FILTER (WHERE dt_solicitacao IS NOT NULL AND dt_realizacao IS NULL))::int AS Nao_Realizados,
    ROUND(100.0 * COUNT(*) FILTER (WHERE dt_solicitacao IS NOT NULL AND dt_realizacao IS NULL)
        / NULLIF(COUNT(*) FILTER (WHERE dt_solicitacao IS NOT NULL), 0), 2)::float8 AS "nao_realizados (%)",

    (COUNT(*) FILTER (WHERE dt_solicitacao IS NOT NULL AND dt_resultado IS NULL))::int AS Sem_resultado,
    ROUND(100.0 * COUNT(*) FILTER (WHERE dt_solicitacao IS NOT NULL AND dt_resultado IS NULL)
        / NULLIF(COUNT(*) FILTER (WHERE dt_solicitacao IS NOT NULL), 0), 2)::float8 AS "sem_resultado (%)",

    (COUNT(*) FILTER (WHERE dt_resultado IS NOT NULL AND dt_solicitacao IS NULL))::int AS Resultados_Externos,
    (COUNT(*) FILTER (WHERE dt_realizacao IS NOT NULL AND dt_solicitacao IS NULL))::int AS Realizacoes_externas

FROM base_periodo
GROUP BY GROUPING SETS (
    (municipio, ano),
    (municipio, ano, trimestre_inicio)
)
ORDER BY municipio, ano, trimestre_inicio NULLS FIRST;
