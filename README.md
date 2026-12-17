# Dashboard DIAna – Governança e Qualidade de Dados

**Pacote de demonstração – versão 1.1**

> **ATENÇÃO – DADOS FICTÍCIOS.** Todos os dados deste pacote foram gerados por programa.
> Não representam pessoas e cadastros dos municípios reais.

---

## 1. Visão geral

Este pacote permite visualizar o dashboard **Governança e Qualidade de Dados** funcionando no Apache Superset, alimentado por um banco PostgreSQL de demonstração.

O processo tem quatro etapas:

1. Configurar a senha local (arquivo `.env`);
2. Subir o banco de demonstração (Docker);
3. Importar o dashboard no Superset;
4. Conferir se os indicadores são exibidos.

### Conteúdo do pacote

| Arquivo | Descrição |
|---|---|
| `README.md` | Este roteiro |
| `docker-compose.yml` | Configuração que sobe o banco de demonstração |
| `.env.example` | Modelo do arquivo de configuração local (copiar para `.env`) |
| `diana_demo.sql` | Dados fictícios (carregados automaticamente na primeira execução) |
| `dashboard_diana.zip` | Dashboard para importação no Superset. **Não descompactar** |
| `sql/` | Pasta com o SQL de cada dataset do dashboard (12 arquivos `.sql`), para leitura e auditoria. Não é necessária para a instalação |

> O arquivo `.env` (com a sua senha) é criado por você no Passo 3 e **não faz parte do pacote**.

---

## 2. Requisitos

Este pacote **não instala** o Docker nem o Superset. Ambos devem estar funcionando antes de começar.

| Requisito | Detalhe |
|---|---|
| Docker Desktop | Instalado e **aberto** (status "running"), com Docker Compose v2. No Windows, requer WSL2 (o próprio Docker Desktop orienta a habilitação). |
| Apache Superset | Em execução e acessível no navegador (normalmente `http://localhost:8088`). |
| Imagem do Superset | Deve terminar em `-dev` (ex.: `apache/superset:latest-dev`). Imagens sem `-dev` geralmente não incluem o driver PostgreSQL (`psycopg2`). Versão específica testada: Superset 6.1.0. |
| Usuário do Superset | Perfil **Admin** (necessário para importar dashboards e editar conexões). |
| Porta 5440 | Livre no computador (usada pelo banco de demonstração). |

**Observações**

- O Superset e o banco de demonstração rodam em containers distintos. Por isso a conexão usa o endereço `host.docker.internal`, disponível no Docker Desktop (Windows e macOS). Para Linux ou Superset sem Docker, veja o Passo 6.
- Não é necessário instalar PostgreSQL, Python ou qualquer outro programa além do Docker e do Superset.

---

## 3. Passo a passo

### Passo 1 – Extrair o pacote

1. Baixe o arquivo `pacote_diana.zip`.
2. Clique com o botão direito e escolha **Extrair tudo...** (não é possível usar os arquivos de dentro do zip).
3. Abra a pasta extraída. Pode haver duas pastas `pacote_diana` aninhadas; entre até a que contém os cinco arquivos e a pasta `sql/` listados na seção 1. Esta é a **pasta do pacote**, onde todos os comandos serão executados.

### Passo 2 – Abrir o terminal na pasta do pacote

1. No Explorador de Arquivos, com a pasta do pacote aberta, clique na barra de endereço.
2. Apague o texto, digite `powershell` e pressione **Enter**.
3. Verifique a pasta com o comando:

```powershell
dir -Force
```

Devem aparecer os cinco arquivos e a pasta `sql/` do pacote (incluindo `.env.example`). Caso contrário, volte ao Passo 1.

### Passo 3 – Criar o arquivo `.env` com a sua senha

O banco **não sobe** sem a variável `POSTGRES_PASSWORD`. Crie o arquivo `.env` a partir do modelo:

```powershell
copy .env.example .env
notepad .env
```

(Linux/macOS: `cp .env.example .env` e edite com o editor de sua preferência.)

No arquivo aberto, substitua `troque-esta-senha` por uma senha de sua escolha, salve e feche. **Anote essa senha**: ela será solicitada na importação do dashboard (Passo 5). Não compartilhe o arquivo `.env`.

> **Atenção ao nome do arquivo.** Ele deve se chamar exatamente `.env` (com ponto, sem extensão). No Windows, o Bloco de Notas pode salvar como `.env.txt`; se isso acontecer, o Docker não o encontra. Confira com `dir -Force` e, se necessário, renomeie: `ren .env.txt .env`.

### Passo 4 – Subir o banco de demonstração

Antes de iniciar, confirme que não existe outro container chamado `db-demo`:

```powershell
docker ps -a
```

Se existir um `db-demo` que não seja deste pacote, interrompa e entre em contato.

> **Já subiu o banco antes (por exemplo, com outra senha)?** O PostgreSQL guarda a senha no volume e ignora a do `.env` nas execuções seguintes. Nesse caso, rode antes `docker compose down -v` (apaga apenas os dados fictícios) e suba de novo.

Suba o banco:

```powershell
docker compose up -d
```

Se aparecer a mensagem "Defina POSTGRES_PASSWORD...", o `.env` não foi criado na pasta do pacote (volte ao Passo 3).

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

> Se você alterou `POSTGRES_USER` ou `POSTGRES_DB` no `.env`, ajuste `-U` e `-d` no comando acima.

### Passo 5 – Importar o dashboard no Superset

1. Acesse o Superset no navegador e entre como **Admin**.
2. No menu superior, clique em **Dashboards**.
3. No canto superior direito, clique no ícone de **importar** (seta para cima).
4. Selecione o arquivo `dashboard_diana.zip` (e **não** o `pacote_diana.zip`).
5. Quando o Superset solicitar a senha do banco, informe **a senha que você definiu no `.env`** (`POSTGRES_PASSWORD`).
6. Clique em **Import**.

Resultado esperado: mensagem de sucesso e o dashboard **Governança & Qualidade de Dados** na lista.

> Se o Superset informar que o item "já existe" e perguntar sobre sobrescrever, aceite somente se for de um teste anterior deste mesmo pacote. Na dúvida, entre em contato.

### Passo 6 – Testar a conexão com o banco

1. Clique em **Settings** (canto superior direito) → **Database Connections**.
2. Na conexão importada (**Esus**), clique no ícone de edição (lápis).
3. Clique em **Test Connection**.

Resultado esperado: **"Connection looks good!"**. Se aparecer, siga para o Passo 7.

**Se a conexão falhar** (ex.: `could not translate host name`), ajuste o endereço do banco:

1. Na janela de edição, localize o campo **SQLAlchemy URI**.
2. Substitua o conteúdo por uma das opções abaixo, conforme o seu ambiente (troque `<SENHA>` pela senha do seu `.env`):

| Ambiente do Superset | URI |
|---|---|
| Docker no Windows ou macOS (caso mais comum) | `postgresql+psycopg2://diana:<SENHA>@host.docker.internal:5440/datalake_demo` |
| Instalado direto no computador (sem Docker) | `postgresql+psycopg2://diana:<SENHA>@127.0.0.1:5440/datalake_demo` |
| Docker no Linux | Veja abaixo |

**Docker no Linux:** `host.docker.internal` não existe por padrão. Inclua o mapeamento no compose **do Superset** (serviço do Superset, não o deste pacote) e reinicie-o:

```yaml
    extra_hosts:
      - "host.docker.internal:host-gateway"
```

Depois use a URI do caso Windows/macOS. Alternativa: usar o IP do computador no lugar de `host.docker.internal`.

3. Clique em **Test Connection** novamente e depois em **Finish/Connect** para salvar.
4. Se a tela continuar exibindo o endereço antigo, feche a janela, pressione **Ctrl+F5** e abra a edição outra vez.

### Passo 7 – Abrir o dashboard e conferir

1. Acesse **Dashboards** → **Governança & Qualidade de Dados**.
2. Pressione **Ctrl+F5** para recarregar sem cache.
3. No menu **⋯** do dashboard, clique em **Refresh dashboard**.

**Critérios de sucesso**

- Filtro **Município = CAMPINORTE**, aba **Rastreamento do Câncer do Colo do Útero**: *População analisada* próxima de **3.240**.
- Ao trocar o município no filtro, os números mudam.
- As abas Completude, Acurácia, Unicidade e Temporalidade abrem sem mensagens de erro.

**Sobre a variação dos valores.** Alguns indicadores calculam a idade (e, no Pré-Natal, a idade gestacional) com a **data atual** (`CURRENT_DATE`). Isso é intencional: o painel representa a situação cadastral *na data da análise*. Por isso os valores podem conter uma pequena variação conforme o dia da execução (ex.: 3.244 foi observado em 11/12/2026 frente à referência de ~3.240). Essa oscilação não indica erro.

Se algum gráfico aparecer em branco, aguarde alguns segundos, execute **Refresh dashboard** e, persistindo, limpe e reaplique o filtro Município.

---

## 4. Recomeçar do zero

Na pasta do pacote:

```powershell
docker compose down -v
docker compose up -d
```

O parâmetro `-v` apaga o banco de demonstração e o recria (**destrutivo**: todos os dados do volume são perdidos; aqui são apenas dados fictícios). No Superset, remova o dashboard importado antes de importar novamente.

Para apenas parar o banco, sem apagar nada: `docker compose stop`

---

## 5. Escopo e limitações

Este pacote é uma demonstração local com carga estática única. Não inclui pipeline contínuo, monitoramento/alertas, backup, TLS ou controle de acesso por linha; esses itens são tratados fora do escopo desta entrega.

---

## 6. Contato

Gabrielle Loany – gabrielle.couto@einstein.br

---

## 7. Histórico de alterações

| Versão | Alterações |
|---|---|
| 1.1 | Senha removida do compose e do README (uso de `.env`/`.env.example`); novo passo de criação do `.env`; imagem PostgreSQL fixada por versão e digest; orientação `extra_hosts` para Linux; explicação sobre `CURRENT_DATE`; numeração das seções corrigida; seção de escopo e histórico; pasta `sql/` com o SQL de cada dataset; descrições preenchidas nos datasets e colunas do dashboard; texto sobre a data de referência na aba Informações Científicas. |
| 1.0 | Versão inicial. |