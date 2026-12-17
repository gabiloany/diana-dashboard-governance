-- Dataset do Superset: UNICIDADE_RASTREAMENTO_CANCER_COLO_UTERO
-- Banco: Esus (datalake_demo) | Linha de cuidado: Rastreamento do Câncer do Colo do Útero
-- Arquivo extraído do dashboard_diana.zip. Cole em Datasets > (dataset) > Edit > SQL.

/* UNICIDADE: CPF e CNS (Rastreamento do Câncer do Colo do Útero)
   Recorte:
   - cadastro ativo
   - idade entre 25 e 64 anos
   - sexo FEMININO, exceto identidade MULHER_TRANS
   - sexo MASCULINO com identidade HOMEM_TRANS
   Duplicidade é medida dentro desse recorte. */

WITH cidadaos AS (

    SELECT 'Campinorte' AS municipio,
           no_sexo::text AS no_sexo,
           tp_identidade_genero::text AS tp_identidade_genero,
           dt_nascimento,
           nu_cpf::text AS nu_cpf,
           nu_cns::text AS nu_cns,
           st_ativo
    FROM campinorte.tb_cidadao

    UNION ALL

    SELECT 'Nilo Peçanha',
           no_sexo::text,
           tp_identidade_genero::text,
           dt_nascimento,
           nu_cpf::text,
           nu_cns::text,
           st_ativo
    FROM nilo_pecanha.tb_cidadao

    UNION ALL

    SELECT 'Florestópolis',
           no_sexo::text,
           tp_identidade_genero::text,
           dt_nascimento,
           nu_cpf::text,
           nu_cns::text,
           st_ativo
    FROM florestopolis.tb_cidadao

    UNION ALL

    SELECT 'São Salvador do Tocantins',
           no_sexo::text,
           tp_identidade_genero::text,
           dt_nascimento,
           nu_cpf::text,
           nu_cns::text,
           st_ativo
    FROM sao_salvador_to.tb_cidadao
),

/* ===== POPULAÇÃO (manter igual nas 3 dimensões) ===== */
populacao_elegivel AS (

    SELECT *
    FROM cidadaos
    WHERE st_ativo = 1
      AND dt_nascimento IS NOT NULL
      AND EXTRACT(YEAR FROM AGE(CURRENT_DATE, dt_nascimento)) BETWEEN 25 AND 64
      AND (
            (UPPER(TRIM(no_sexo)) = 'FEMININO'
             AND COALESCE(UPPER(TRIM(tp_identidade_genero)), '') <> 'MULHER_TRANS')
            OR
            (UPPER(TRIM(no_sexo)) = 'MASCULINO'
             AND UPPER(TRIM(tp_identidade_genero)) = 'HOMEM_TRANS')
          )
),

/* ===== IDENTIFICADORES NORMALIZADOS ===== */
limpa AS (

    SELECT
        municipio,
        NULLIF(REGEXP_REPLACE(nu_cpf, '\D', '', 'g'), '') AS cpf_limpo,
        NULLIF(REGEXP_REPLACE(nu_cns, '\D', '', 'g'), '') AS cns_limpo
    FROM populacao_elegivel
),

ids AS (

    SELECT
        municipio,
        CASE WHEN cpf_limpo ~ '^(\d)\1{10}$' THEN NULL ELSE cpf_limpo END AS cpf,
        CASE WHEN cns_limpo ~ '^(\d)\1{14}$' THEN NULL ELSE cns_limpo END AS cns
    FROM limpa
),

/* ===== QUANTAS VEZES CADA CPF/CNS APARECE NO MUNICÍPIO ===== */
duplicidade AS (

    SELECT
        municipio,
        cpf,
        cns,
        COUNT(*) OVER (PARTITION BY municipio, cpf) AS qtd_cpf,
        COUNT(*) OVER (PARTITION BY municipio, cns) AS qtd_cns
    FROM ids
),

resumo AS (

    SELECT
        municipio,
        COUNT(*) AS total_elegivel,

        COUNT(cpf) AS qtd_avaliavel_cpf,
        COUNT(*) FILTER (WHERE cpf IS NOT NULL AND qtd_cpf > 1) AS qtd_dup_cpf,

        COUNT(cns) AS qtd_avaliavel_cns,
        COUNT(*) FILTER (WHERE cns IS NOT NULL AND qtd_cns > 1) AS qtd_dup_cns

    FROM duplicidade
    GROUP BY municipio
),

municipios AS (

    SELECT 'Campinorte' AS municipio
    UNION ALL SELECT 'Nilo Peçanha'
    UNION ALL SELECT 'São Salvador do Tocantins'
    UNION ALL SELECT 'Florestópolis'
),

resultado AS (

    SELECT
        m.municipio,
        c.campo,
        r.total_elegivel,
        c.qtd_avaliavel,
        c.qtd_duplicados

    FROM municipios m
    LEFT JOIN resumo r
           ON r.municipio = m.municipio
    CROSS JOIN LATERAL (
        VALUES
            ('CPF', r.qtd_avaliavel_cpf, r.qtd_dup_cpf),
            ('CNS', r.qtd_avaliavel_cns, r.qtd_dup_cns)
    ) AS c(campo, qtd_avaliavel, qtd_duplicados)
),

calc AS (

    SELECT
        *,
        qtd_avaliavel - qtd_duplicados AS qtd_unicos,
        ROUND(100.0 * (qtd_avaliavel - qtd_duplicados)
              / NULLIF(qtd_avaliavel, 0), 1) AS percentual_unicidade
    FROM resultado
),

final AS (

    SELECT
        municipio,
        campo,
        COALESCE(total_elegivel, 0)       AS total_elegivel,
        COALESCE(qtd_avaliavel, 0)        AS qtd_avaliavel,
        COALESCE(qtd_unicos, 0)           AS qtd_unicos,
        COALESCE(qtd_duplicados, 0)       AS qtd_duplicados,
        COALESCE(percentual_unicidade, 0) AS percentual_unicidade,

        COALESCE(ROUND(AVG(percentual_unicidade) OVER (PARTITION BY municipio), 1), 0)
                                          AS percentual_unicidade_geral,

        CASE
            WHEN COALESCE(qtd_avaliavel, 0) = 0 THEN 'Sem dados'
            WHEN percentual_unicidade < 70      THEN 'Crítico'
            WHEN percentual_unicidade < 85      THEN 'Atenção'
            ELSE 'Adequado'
        END AS faixa_status
    FROM calc
)

SELECT
    'Rastreamento do Câncer do Colo do Útero' AS linha_cuidado,
    f.municipio,
    f.total_elegivel,

    f.campo                      AS "Campo",
    f.qtd_avaliavel              AS "Registros Avaliados",
    f.qtd_unicos                 AS "Registros Únicos",
    f.qtd_duplicados             AS "Registros Duplicados",
    f.percentual_unicidade       AS "Unicidade (%)",
    f.percentual_unicidade_geral AS "Unicidade Geral (%)",
    f.faixa_status               AS "Escore"

FROM final f
ORDER BY f.municipio, f.campo;
