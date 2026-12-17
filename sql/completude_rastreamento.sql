-- Dataset do Superset: COMPLETUDE_RASTREAMENTO_CANCER_COLO_UTERO
-- Banco: Esus (datalake_demo) | Linha de cuidado: Rastreamento do Câncer do Colo do Útero
-- Arquivo extraído do dashboard_diana.zip. Cole em Datasets > (dataset) > Edit > SQL.

/* COMPLETUDE */
WITH cidadaos AS (

    SELECT 'Campinorte' AS municipio,
           no_sexo::text AS no_sexo,
           tp_identidade_genero::text AS tp_identidade_genero,
           dt_nascimento, no_cidadao, nu_cpf,
           nu_cns,
           ds_logradouro,
           nu_telefone_celular, st_ativo
    FROM campinorte.tb_cidadao

    UNION ALL

    SELECT 'Nilo Peçanha',
           no_sexo::text,
           tp_identidade_genero::text,
           dt_nascimento, no_cidadao, nu_cpf,
           nu_cns,
           ds_logradouro,
           nu_telefone_celular, st_ativo
    FROM nilo_pecanha.tb_cidadao

    UNION ALL

    SELECT 'Florestópolis',
           no_sexo::text,
           tp_identidade_genero::text,
           dt_nascimento, no_cidadao, nu_cpf,
           nu_cns,
           ds_logradouro,
           nu_telefone_celular, st_ativo
    FROM florestopolis.tb_cidadao

    UNION ALL

    SELECT 'São Salvador do Tocantins',
           no_sexo::text,
           tp_identidade_genero::text,
           dt_nascimento, no_cidadao, nu_cpf,
           nu_cns,
           ds_logradouro,
           nu_telefone_celular, st_ativo
    FROM sao_salvador_to.tb_cidadao
),

base_classificada AS (

    SELECT
        *,
        CASE
            WHEN NULLIF(TRIM(no_sexo), '') IS NULL THEN
                'Sem sexo informado'

            WHEN UPPER(TRIM(no_sexo)) IN ('FEMININO', '1')
             AND UPPER(TRIM(tp_identidade_genero)) = 'MULHER_TRANS' THEN
                'Não elegível'

            WHEN UPPER(TRIM(no_sexo)) IN ('FEMININO', '1') THEN
                'Elegível'

            WHEN UPPER(TRIM(no_sexo)) IN ('MASCULINO', '0')
             AND UPPER(TRIM(tp_identidade_genero)) = 'HOMEM_TRANS' THEN
                'Elegível (confirmar anatomia)'

            WHEN UPPER(TRIM(no_sexo)) IN ('MASCULINO', '0')
             AND UPPER(TRIM(tp_identidade_genero)) IN (
                 'MULHER_TRANS',
                 'OUTRO_IDENTIDADE_GENERO'
             ) THEN
                'Indeterminado'

            WHEN UPPER(TRIM(no_sexo)) IN ('MASCULINO', '0')
             AND (
                 NULLIF(TRIM(tp_identidade_genero), '') IS NULL
                 OR UPPER(TRIM(tp_identidade_genero)) = 'HOMEM_CIS'
             ) THEN
                'Não elegível'

            ELSE 'Necessita validação'
        END AS categoria_elegibilidade

    FROM cidadaos
),

populacao_elegivel AS (

    SELECT *
    FROM base_classificada
    WHERE st_ativo = 1
      AND dt_nascimento IS NOT NULL
      AND EXTRACT(YEAR FROM AGE(CURRENT_DATE, dt_nascimento)) BETWEEN 25 AND 64
      AND categoria_elegibilidade IN (
          'Elegível',
          'Elegível (confirmar anatomia)'
      )
),

resumo AS (

    SELECT
        municipio,

        COUNT(*) AS total_elegivel,

        SUM(CASE
                WHEN NULLIF(TRIM(tp_identidade_genero), '') IS NOT NULL
                 AND UPPER(TRIM(tp_identidade_genero)) NOT IN (
                     'INDETERMINADO', 'NÃO PREENCHIDO', 'NAO PREENCHIDO'
                 )
                THEN 1 ELSE 0
            END) AS qtd_identidade_genero,

        SUM(CASE
                WHEN NULLIF(TRIM(ds_logradouro::text), '') IS NOT NULL
                THEN 1 ELSE 0
            END) AS qtd_endereco,

        SUM(CASE
                WHEN NULLIF(TRIM(no_sexo), '') IS NOT NULL
                 AND UPPER(TRIM(no_sexo)) NOT IN (
                     'INDETERMINADO', 'NÃO PREENCHIDO', 'NAO PREENCHIDO'
                 )
                THEN 1 ELSE 0
            END) AS qtd_sexo,

        SUM(CASE
                WHEN NULLIF(TRIM(nu_telefone_celular::text), '') IS NOT NULL
                THEN 1 ELSE 0
            END) AS qtd_telefone,

        SUM(CASE
                WHEN NULLIF(TRIM(nu_cpf::text), '') IS NOT NULL
                THEN 1 ELSE 0
            END) AS qtd_cpf,

        SUM(CASE
                WHEN NULLIF(TRIM(nu_cns::text), '') IS NOT NULL
                THEN 1 ELSE 0
            END) AS qtd_cns,

        SUM(CASE WHEN dt_nascimento IS NOT NULL THEN 1 ELSE 0 END) AS qtd_data_nascimento,

        SUM(CASE
                WHEN NULLIF(TRIM(no_cidadao::text), '') IS NOT NULL
                THEN 1 ELSE 0
            END) AS qtd_nome

    FROM populacao_elegivel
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
        c.qtd_preenchida,
        r.total_elegivel - c.qtd_preenchida AS qtd_ausente,
        ROUND(100.0 * c.qtd_preenchida / NULLIF(r.total_elegivel, 0), 1) AS percentual_completude

    FROM municipios m
    LEFT JOIN resumo r
           ON r.municipio = m.municipio
    CROSS JOIN LATERAL (
        VALUES
            ('Identidade de gênero', r.qtd_identidade_genero),
            ('Endereço',             r.qtd_endereco),
            ('Sexo',                 r.qtd_sexo),
            ('Telefone celular',     r.qtd_telefone),
            ('CPF',                  r.qtd_cpf),
            ('CNS',                  r.qtd_cns),
            ('Data de nascimento',   r.qtd_data_nascimento),
            ('Nome',                 r.qtd_nome)
    ) AS c(campo, qtd_preenchida)
),

-- Valores calculados uma única vez
final AS (

    SELECT
        municipio,
        campo,
        COALESCE(total_elegivel, 0)        AS total_elegivel,
        COALESCE(qtd_preenchida, 0)        AS qtd_preenchida,
        COALESCE(qtd_ausente, 0)           AS qtd_ausente,
        COALESCE(percentual_completude, 0) AS percentual_completude,
        CASE
            WHEN COALESCE(total_elegivel, 0) = 0 THEN 'Sem dados'
            WHEN percentual_completude < 70      THEN 'Crítico'
            WHEN percentual_completude < 85      THEN 'Atenção'
            ELSE 'Adequado'
        END AS faixa_status
    FROM resultado
)

SELECT
    'Rastreamento do Câncer do Colo do Útero' AS linha_cuidado,
    f.municipio,
    f.total_elegivel,

    f.campo                 AS "Campo",
    f.qtd_preenchida        AS "Registros Preenchidos",
    f.qtd_ausente           AS "Registros Ausentes",
    f.percentual_completude AS "Completude (%)",
    f.faixa_status          AS "Escore"

FROM final f
ORDER BY f.municipio, f.campo;
