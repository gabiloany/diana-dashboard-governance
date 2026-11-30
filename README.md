# Dashboard DIAna – Governança e Qualidade de Dados

**Pacote de demonstração**

> **ATENÇÃO – DADOS FICTÍCIOS.** Todos os dados deste pacote foram gerados por programa.
> Não representam pessoas e cadastros dos municípios reais.

---

## 1. Visão geral

Este pacote permite visualizar o dashboard **Governança e Qualidade de Dados** funcionando no Apache Superset, alimentado por um banco PostgreSQL de demonstração.

O processo tem três etapas:

1. Subir o banco de demonstração (Docker);
2. Importar o dashboard no Superset;
3. Conferir se os indicadores são exibidos.

### Conteúdo do pacote

| Arquivo | Descrição |
|---|---|
| `README.md` | Este roteiro |
| `docker-compose.yml` | Configuração que sobe o banco de demonstração |
| `diana_demo.sql` | Dados fictícios (carregados automaticamente na primeira execução) |
| `dashboard_diana.zip` | Dashboard para importação no Superset. **Não descompactar** |

---

## 2. Requisitos

Este pacote **não instala** o Docker nem o Superset. Ambos devem estar funcionando antes de começar.

| Requisito | Detalhe |
|---|---|
| Docker Desktop | Instalado e **aberto** (status "running"), com Docker Compose v2. No Windows, requer WSL2 (o próprio Docker Desktop orienta a habilitação). |
| Apache Superset | Em execução e acessível no navegador (normalmente `http://localhost:8088`). |
| Imagem do Superset | Deve terminar em `-dev` (ex.: `apache/superset:latest-dev`). Imagens sem `-dev` geralmente não incluem o driver PostgreSQL (`psycopg2`). |
| Usuário do Superset | Perfil **Admin** (necessário para importar dashboards e editar conexões). |
| Porta 5440 | Livre no computador (usada pelo banco de demonstração). |

**Observações**

- O Superset e o banco de demonstração rodam em containers distintos. Por isso a conexão usa o endereço `host.docker.internal`, disponível no Docker Desktop (Windows e macOS). Para Linux ou Superset sem Docker, veja o Passo 5.
- Não é necessário instalar PostgreSQL, Python ou qualquer outro programa além do Docker e do Superset.

---

## 3. Passo a passo

### Passo 1 – Extrair o pacote

1. Baixe o arquivo `pacote_diana.zip`.
2. Clique com o botão direito e escolha **Extrair tudo...** (não é possível usar os arquivos de dentro do zip).
3. Abra a pasta extraída. Pode haver duas pastas `pacote_diana` aninhadas; entre até a que contém os quatro arquivos listados na seção 1. Esta é a **pasta do pacote**, onde todos os comandos serão executados.

### Passo 2 – Abrir o terminal na pasta do pacote

1. No Explorador de Arquivos, com a pasta do pacote aberta, clique na barra de endereço.
2. Apague o texto, digite `powershell` e pressione **Enter**.
3. Verifique a pasta com o comando:

```powershell
dir
```

Devem aparecer os quatro arquivos do pacote. Caso contrário, volte ao Passo 1.

### Passo 3 – Subir o banco de demonstração

Antes de iniciar, confirme que não existe outro container chamado `db-demo`:

```powershell
docker ps -a
```

Se existir um `db-demo` que não seja deste pacote, interrompa e entre em contato.

Suba o banco:

```powershell
docker compose up -d
```

Na primeira execução, o Docker baixa o PostgreSQL e carrega os dados (1 a 2 minutos). Acompanhe o status:

```powershell
docker compose ps
```

Repita até a coluna **STATUS** indicar `healthy` (enquanto estiver `starting`, ainda está carregando).

Confira os dados (comando em uma única linha):

```powershell
docker exec db-demo psql -U diana -d datalake_demo -c "select 'campinorte' municipio, count(*) from campinorte.tb_cidadao union all select 'nilo_pecanha', count(*) from nilo_pecanha.tb_cidadao union all select 'florestopolis', count(*) from florestopolis.tb_cidadao union all select 'sao_salvador_to', count(*) from sao_salvador_to.tb_cidadao;"
```

Resultado esperado:

| municipio | count |
|---|---|
| campinorte | 12000 |
| nilo_pecanha | 6000 |
| florestopolis | 5000 |
| sao_salvador_to | 4000 |

### Passo 4 – Importar o dashboard no Superset

1. Acesse o Superset no navegador e entre como **Admin**.
2. No menu superior, clique em **Dashboards**.
3. No canto superior direito, clique no ícone de **importar** (seta para cima).
4. Selecione o arquivo `dashboard_diana.zip` (e **não** o `pacote_diana.zip`).
5. Quando o Superset solicitar a senha do banco, informe: `diana_demo`
6. Clique em **Import**.

Resultado esperado: mensagem de sucesso e o dashboard **DIAna · Governança e Qualidade de Dados** na lista.

> Se o Superset informar que o item "já existe" e perguntar sobre sobrescrever, aceite somente se for de um teste anterior deste mesmo pacote. Na dúvida, entre em contato.

### Passo 5 – Testar a conexão com o banco

1. Clique em **Settings** (canto superior direito) → **Database Connections**.
2. Na conexão importada (**Esus**), clique no ícone de edição (lápis).
3. Clique em **Test Connection**.

Resultado esperado: **"Connection looks good!"**. Se aparecer, siga para o Passo 6.

**Se a conexão falhar** (ex.: `could not translate host name`), ajuste o endereço do banco:

1. Na janela de edição, localize o campo **SQLAlchemy URI**.
2. Substitua o conteúdo por uma das opções abaixo, conforme o seu ambiente:

| Ambiente do Superset | URI |
|---|---|
| Docker no Windows ou macOS (caso mais comum) | `postgresql+psycopg2://diana:diana_demo@host.docker.internal:5440/datalake_demo` |
| Instalado direto no computador (sem Docker) | `postgresql+psycopg2://diana:diana_demo@127.0.0.1:5440/datalake_demo` |
| Docker no Linux | `host.docker.internal` não existe por padrão. Use o IP do computador no lugar dele ou entre em contato. |

3. Clique em **Test Connection** novamente e depois em **Finish/Connect** para salvar.
4. Se a tela continuar exibindo o endereço antigo, feche a janela, pressione **Ctrl+F5** e abra a edição outra vez.

### Passo 6 – Abrir o dashboard e conferir

1. Acesse **Dashboards** → **DIAna · Governança e Qualidade de Dados**.
2. Pressione **Ctrl+F5** para recarregar sem cache.
3. No menu **⋯** do dashboard, clique em **Refresh dashboard**.

**Critérios de sucesso**

- Filtro **Município = CAMPINORTE**, aba **Rastreamento do Câncer do Colo do Útero**: *População analisada* próxima de **3.240**.
- Ao trocar o município no filtro, os números mudam.
- As abas Completude, Acurácia, Unicidade e Temporalidade abrem sem mensagens de erro.

Os valores podem variar 1 a 2 pontos percentuais, pois as idades são calculadas com a data atual.

Se algum gráfico aparecer em branco, aguarde alguns segundos, execute **Refresh dashboard** e, persistindo, limpe e reaplique o filtro Município.

---

## 4. Recomeçar do zero

Na pasta do pacote:

```powershell
docker compose down -v
docker compose up -d
```

O parâmetro `-v` apaga o banco de demonstração e o recria. No Superset, remova o dashboard importado antes de importar novamente.

Para apenas parar o banco, sem apagar nada: `docker compose stop`

---

## 6. Contato

Gabrielle Loany – gabrielle.couto@einstein.br
