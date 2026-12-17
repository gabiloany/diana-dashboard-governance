-- Dataset do Superset: COMPLETUDE_PRE_NATAL
-- Banco: Esus (datalake_demo) | Linha de cuidado: Pré-Natal
-- Arquivo extraído do dashboard_diana.zip. Cole em Datasets > (dataset) > Edit > SQL.

/* COMPLETUDE — PRÉ-NATAL (por município)
   Campinorte, Florestópolis, Nilo Peçanha e São Salvador do Tocantins.
*/
 
WITH pre_natal AS (
 
    SELECT 'Campinorte' AS municipio,
           co_prontuario, dt_ultima_menstruacao, dt_desfecho
    FROM campinorte.tb_pre_natal
 
    UNION ALL
 
    SELECT 'Florestópolis',
           co_prontuario, dt_ultima_menstruacao, dt_desfecho
    FROM florestopolis.tb_pre_natal
 
    UNION ALL
 
    SELECT 'Nilo Peçanha',
           co_prontuario, dt_ultima_menstruacao, dt_desfecho
    FROM nilo_pecanha.tb_pre_natal
 
    UNION ALL
 
    SELECT 'São Salvador do Tocantins',
           co_prontuario, dt_ultima_menstruacao, dt_desfecho
    FROM sao_salvador_to.tb_pre_natal
),
 
-- Total de registros existentes na tabela de pré-natal
total_prenatal AS (
 
    SELECT 'Campinorte' AS municipio,
           COUNT(*) AS qtd_registros
    FROM campinorte.tb_pre_natal
 
    UNION ALL
 
    SELECT 'Florestópolis',
           COUNT(*)
    FROM florestopolis.tb_pre_natal
 
    UNION ALL
 
    SELECT 'Nilo Peçanha',
           COUNT(*)
    FROM nilo_pecanha.tb_pre_natal
 
    UNION ALL
 
    SELECT 'São Salvador do Tocantins',
           COUNT(*)
    FROM sao_salvador_to.tb_pre_natal
),
 
base AS (
 
    SELECT 'Campinorte' AS municipio,
           pn.co_prontuario, pn.dt_ultima_menstruacao,
           p.co_cidadao, c.no_cidadao, c.nu_cpf, c.st_ativo,
           c.dt_nascimento, c.nu_cns, c.ds_logradouro, c.nu_telefone_celular
    FROM campinorte.tb_pre_natal pn
    INNER JOIN campinorte.tb_prontuario p ON pn.co_prontuario = p.co_seq_prontuario
    INNER JOIN campinorte.tb_cidadao c ON p.co_cidadao = c.co_seq_cidadao
 
    UNION ALL
 
    SELECT 'Florestópolis',
           pn.co_prontuario, pn.dt_ultima_menstruacao,
           p.co_cidadao, c.no_cidadao, c.nu_cpf, c.st_ativo,
           c.dt_nascimento, c.nu_cns, c.ds_logradouro, c.nu_telefone_celular
    FROM florestopolis.tb_pre_natal pn
    INNER JOIN florestopolis.tb_prontuario p ON pn.co_prontuario = p.co_seq_prontuario
    INNER JOIN florestopolis.tb_cidadao c ON p.co_cidadao = c.co_seq_cidadao
 
    UNION ALL
 
    SELECT 'Nilo Peçanha',
           pn.co_prontuario, pn.dt_ultima_menstruacao,
           p.co_cidadao, c.no_cidadao, c.nu_cpf, c.st_ativo,
           c.dt_nascimento, c.nu_cns, c.ds_logradouro, c.nu_telefone_celular
    FROM nilo_pecanha.tb_pre_natal pn
    INNER JOIN nilo_pecanha.tb_prontuario p ON pn.co_prontuario = p.co_seq_prontuario
    INNER JOIN nilo_pecanha.tb_cidadao c ON p.co_cidadao = c.co_seq_cidadao
 
    UNION ALL
 
    SELECT 'São Salvador do Tocantins',
           pn.co_prontuario, pn.dt_ultima_menstruacao,
           p.co_cidadao, c.no_cidadao, c.nu_cpf, c.st_ativo,
           c.dt_nascimento, c.nu_cns, c.ds_logradouro, c.nu_telefone_celular
    FROM sao_salvador_to.tb_pre_natal pn
    INNER JOIN sao_salvador_to.tb_prontuario p ON pn.co_prontuario = p.co_seq_prontuario
    INNER JOIN sao_salvador_to.tb_cidadao c ON p.co_cidadao = c.co_seq_cidadao
),
 
medicao AS (
 
    SELECT 'Campinorte' AS municipio,
           m.nu_medicao_peso, m.nu_medicao_altura,
           m.nu_medicao_pressao_arterial, m.nu_medicao_glicemia
    FROM campinorte.tb_medicao m
    INNER JOIN campinorte.tb_atend_prof ap ON m.co_atend_prof = ap.co_seq_atend_prof
    WHERE ap.tp_atend_prof = 8
 
    UNION ALL
 
    SELECT 'Florestópolis',
           m.nu_medicao_peso, m.nu_medicao_altura,
           m.nu_medicao_pressao_arterial, m.nu_medicao_glicemia
    FROM florestopolis.tb_medicao m
    INNER JOIN florestopolis.tb_atend_prof ap ON m.co_atend_prof = ap.co_seq_atend_prof
    WHERE ap.tp_atend_prof = 8
 
    UNION ALL
 
    SELECT 'Nilo Peçanha',
           m.nu_medicao_peso, m.nu_medicao_altura,
           m.nu_medicao_pressao_arterial, m.nu_medicao_glicemia
    FROM nilo_pecanha.tb_medicao m
    INNER JOIN nilo_pecanha.tb_atend_prof ap ON m.co_atend_prof = ap.co_seq_atend_prof
    WHERE ap.tp_atend_prof = 8
 
    UNION ALL
 
    SELECT 'São Salvador do Tocantins',
           m.nu_medicao_peso, m.nu_medicao_altura,
           m.nu_medicao_pressao_arterial, m.nu_medicao_glicemia
    FROM sao_salvador_to.tb_medicao m
    INNER JOIN sao_salvador_to.tb_atend_prof ap ON m.co_atend_prof = ap.co_seq_atend_prof
    WHERE ap.tp_atend_prof = 8
),
 
total AS (
 
    SELECT municipio,
           COUNT(DISTINCT co_cidadao) FILTER (WHERE st_ativo = 1) AS qtd_mulheres
    FROM base
    GROUP BY municipio
),
 
resumo_base AS (
 
    SELECT
        municipio,
 
        COUNT(DISTINCT co_cidadao) FILTER (WHERE st_ativo = 1 AND no_cidadao IS NOT NULL) AS nome_pre,
        COUNT(DISTINCT co_cidadao) FILTER (WHERE st_ativo = 1 AND no_cidadao IS NULL) AS nome_aus,
 
        COUNT(DISTINCT co_cidadao) FILTER (WHERE st_ativo = 1 AND nu_cpf IS NOT NULL) AS cpf_pre,
        COUNT(DISTINCT co_cidadao) FILTER (WHERE st_ativo = 1 AND nu_cpf IS NULL) AS cpf_aus,
 
        COUNT(DISTINCT co_cidadao) FILTER (WHERE st_ativo = 1 AND dt_nascimento IS NOT NULL) AS dtnasc_pre,
        COUNT(DISTINCT co_cidadao) FILTER (WHERE st_ativo = 1 AND dt_nascimento IS NULL) AS dtnasc_aus,
 
        COUNT(DISTINCT co_cidadao) FILTER (WHERE st_ativo = 1 AND nu_cns IS NOT NULL) AS cns_pre,
        COUNT(DISTINCT co_cidadao) FILTER (WHERE st_ativo = 1 AND nu_cns IS NULL) AS cns_aus,
 
        COUNT(DISTINCT co_cidadao) FILTER (WHERE st_ativo = 1 AND ds_logradouro IS NOT NULL) AS end_pre,
        COUNT(DISTINCT co_cidadao) FILTER (WHERE st_ativo = 1 AND ds_logradouro IS NULL) AS end_aus,
 
        COUNT(DISTINCT co_cidadao) FILTER (WHERE st_ativo = 1 AND nu_telefone_celular IS NOT NULL) AS tel_pre,
        COUNT(DISTINCT co_cidadao) FILTER (WHERE st_ativo = 1 AND nu_telefone_celular IS NULL) AS tel_aus,
 
        -- DUM: uma linha por gestação, sem filtro de ativos
        COUNT(*) FILTER (WHERE dt_ultima_menstruacao IS NOT NULL) AS dum_pre,
        COUNT(*) FILTER (WHERE dt_ultima_menstruacao IS NULL) AS dum_aus
 
    FROM base
    GROUP BY municipio
),
 
resumo_medicao AS (
 
    SELECT
        municipio,
 
        COUNT(*) FILTER (WHERE nu_medicao_peso IS NOT NULL) AS peso_pre,
        COUNT(*) FILTER (WHERE nu_medicao_peso IS NULL) AS peso_aus,
 
        COUNT(*) FILTER (WHERE nu_medicao_altura IS NOT NULL) AS altura_pre,
        COUNT(*) FILTER (WHERE nu_medicao_altura IS NULL) AS altura_aus,
 
        COUNT(*) FILTER (WHERE nu_medicao_pressao_arterial IS NOT NULL) AS pa_pre,
        COUNT(*) FILTER (WHERE nu_medicao_pressao_arterial IS NULL) AS pa_aus,
 
        COUNT(*) FILTER (WHERE nu_medicao_glicemia IS NOT NULL) AS glic_pre,
        COUNT(*) FILTER (WHERE nu_medicao_glicemia IS NULL) AS glic_aus
 
    FROM medicao
    GROUP BY municipio
),
 
desfecho AS (
 
    SELECT
        municipio,
        COUNT(*) FILTER (WHERE dt_desfecho IS NOT NULL) AS desf_pre,
        COUNT(*) FILTER (
            WHERE dt_ultima_menstruacao IS NOT NULL
              AND dt_desfecho IS NULL
              AND dt_ultima_menstruacao <= CURRENT_DATE - INTERVAL '294 days'
        ) AS desf_aus
 
    FROM pre_natal
    GROUP BY municipio
),
 
municipios AS (
 
    SELECT 'Campinorte' AS municipio
    UNION ALL SELECT 'Nilo Peçanha'
    UNION ALL SELECT 'São Salvador do Tocantins'
    UNION ALL SELECT 'Florestópolis'
),
 
campos AS (
 
    SELECT
        m.municipio,
        t.qtd_mulheres,
        tp.qtd_registros,
        c.ordem,
        c.campo,
        c.qtd_preenchida,
        c.qtd_ausente
 
    FROM municipios m
 
    LEFT JOIN total t
        ON t.municipio = m.municipio
 
    LEFT JOIN total_prenatal tp
        ON tp.municipio = m.municipio
 
    LEFT JOIN resumo_base r
        ON r.municipio = m.municipio
 
    LEFT JOIN resumo_medicao u
        ON u.municipio = m.municipio
 
    LEFT JOIN desfecho d
        ON d.municipio = m.municipio
 
    CROSS JOIN LATERAL (
        VALUES
            (1,  'Altura[²]',             u.altura_pre,  u.altura_aus),
            (2,  'CNS',                r.cns_pre,     r.cns_aus),
            (3,  'CPF',                r.cpf_pre,     r.cpf_aus),
            (4,  'Data de desfecho[¹]',   d.desf_pre,    d.desf_aus),
            (5,  'Data de nascimento', r.dtnasc_pre,  r.dtnasc_aus),
            (6,  'DUM',                r.dum_pre,     r.dum_aus),
            (7,  'Endereço',           r.end_pre,     r.end_aus),
            (8,  'Glicemia[²]',           u.glic_pre,    u.glic_aus),
            (9,  'Nome',               r.nome_pre,    r.nome_aus),
            (10, 'Peso[²]',               u.peso_pre,    u.peso_aus),
            (11, 'Pressão arterial[²]',   u.pa_pre,      u.pa_aus),
            (12, 'Telefone celular',   r.tel_pre,     r.tel_aus)
    ) AS c(ordem, campo, qtd_preenchida, qtd_ausente)
),
 
calc AS (
 
    SELECT
        c.*,
        c.qtd_preenchida + c.qtd_ausente AS total_avaliado,
        ROUND(
            100.0 * c.qtd_preenchida
            / NULLIF(c.qtd_preenchida + c.qtd_ausente, 0), 1
        ) AS percentual_completude
 
    FROM campos c
),
 
final AS (
 
    SELECT
        calc.*,
        CASE
            WHEN total_avaliado IS NULL OR total_avaliado = 0 THEN 'Sem dados'
            WHEN percentual_completude < 70 THEN 'Crítico'
            WHEN percentual_completude < 85 THEN 'Atenção'
            ELSE 'Adequado'
        END AS faixa_status
 
    FROM calc
)
 
SELECT
    'Pré Natal' AS linha_cuidado,
    f.municipio,
    f.qtd_registros AS "Total de Registros Pré-Natal",
    f.qtd_mulheres AS "Total de Mulheres",
    f.total_avaliado,
 
    f.ordem AS ordem,
    f.campo AS "Campo",
    f.qtd_preenchida AS "Registros Preenchidos",
    f.qtd_ausente AS "Registros Ausentes",
    f.percentual_completude AS "Completude (%)",
    f.faixa_status AS "Escore"
 
FROM final f
ORDER BY f.municipio, f.ordem;
