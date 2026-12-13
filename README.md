# MAPC 2016 — Sistema Multiagentes em JaCaMo (USP / PCS-5703)

Este repositório contém a implementação de uma equipe de agentes autônomos e cooperativos para o **Multi-Agent Programming Contest 2016 (MAPC 2016 — cenário *Agents in the City*)**, combinando o framework **JaCaMo** (**Jason** + **CArtAgO** + **Moise**), a interface padrão **EIS** (`eismassim`), agentes de referência em Java, o servidor oficial **MASSim** e os mapas viários do OpenStreetMap.

Pendências operacionais e próximo passo: detalhes no [estado do projeto](control/STATUS.md).

O [guia de instalação e execução](docs/installation.md) cobre Windows e Ubuntu. Os guias de arquitetura, a história do projeto e as regras da competição estão no [índice da documentação](#documentação).

---

## Origem e Evolução do Projeto (2016 → 2026)

```mermaid
flowchart TD
    O1["1º Semestre de 2016 — Disciplina PCS-5703 (Poli-USP): Prof. Jaime Sichman e Profa. Anarosa Brandão"]
    O2["Junho de 2016 — Grupo 1: Prova de Conceito do Material 3"]
    O3["Dezembro de 2026 — Saneamento em OpenJDK 21 LTS, Gradle Wrapper 8.10.2 e Motor Oficial MASSim 1.3.2"]
    O4["Dezembro de 2026 — Quatro Esquadrões Contínuos (16/16 ativos) com Sincronismo Exato até o Passo 1000"]

    O1 --> O2
    O2 -->|"Dez anos depois"| O3
    O3 --> O4
```

### A Origem na Pós-Graduação da USP (2016)
O projeto foi desenvolvido pelo **Grupo 1** como exercício prático da disciplina de pós-graduação **PCS-5703 — Sistemas Multiagentes**, oferecida pela Escola Politécnica da USP no primeiro semestre de 2016 e ministrada por **Jaime Simão Sichman** e **Anarosa Alves Franco Brandão**. Com colaboração técnica entre grupos da turma, o pacote base da competição foi separado nas três camadas do JaCaMo. A estratégia priorizou trabalhos de preço fixo (`pricedJobs`) e a montagem cooperativa de `material3`. A demonstração ocorreu em **17 de junho de 2016** e foi seguida de um convite para inscrição no torneio mundial.

O Grupo 1 era formado pelos discentes Eduardo Bertassi, Igor C. A. de Lima e Rosalia Caya. Uma versão anterior do projeto está disponível no [repositório de Igor](https://github.com/igorcadelima/mapc-g1-pcs5703).

### O Resgate e a Evolução Dez Anos Depois (2026)
Em **dezembro de 2026**, o código foi resgatado sobre **OpenJDK 21 LTS** e **Gradle Wrapper**, atualizado para o motor oficial final do torneio de setembro de 2016 (`agentcontest-2016-1.3.2` e `eismassim-2.8`), convertido integralmente para **UTF-8**, restaurado nos monitores gráficos (desktop HTTPS e navegador web) e expandido com o modo **`--continuous`**: quatro esquadrões autônomos operando durante todos os 1000 passos, com reserva dinâmica de trabalhos, proteção contra lojas abusivas, recarga autônoma, serviço de guincho e correção das causas profundas de dessincronização multiagente. A narrativa completa está em [docs/origin-story/README.md](docs/origin-story/README.md).

---

## Visão Geral do Framework JaCaMo no Projeto

O Time A utiliza o meta-modelo **JaCaMo** (BOISSIER et al., 2013) para separar claramente raciocínio individual, interação com o ambiente e governança coletiva:

```mermaid
flowchart TD
    MO["Moise (src/org/): define papéis (Carro, Drone, Moto, Caminhão), missões e normas"]
    JA["Jason (src/usp/mapc/g1/agt/): raciocínio BDI em AgentSpeak sobre crenças e metas"]
    CA["CArtAgO + EIS (src/usp/mapc/g1/env/): artefatos EISArtifact e Translator sobre TCP/XML"]

    MO -->|"Obrigações normativas via artefatos ORA4MAS"| JA
    JA -->|"Operações (@OPERATION action) e cumprimento de metas"| CA
    CA -->|"Propriedades observáveis (+step, +charge, +pricedJob)"| JA
```

A explicação detalhada de cada pilar e de como programá-los está em [docs/architecture/README.md](docs/architecture/README.md).

---

## O Cenário City e o Papel dos Times (2016 vs. 2026)

No cenário **Agents in the City** (TU Clausthal), duas equipes de **16 veículos** circulam pelas ruas reais de Londres, Hannover, Clausthal ou San Francisco comprando matérias-primas e ferramentas (`shop`), montando produtos compostos em oficinas (`workshop`), recarregando baterias (`chargingStation`) e entregando encomendas em armazéns (`storage`). Regras completas e portal navegável em [docs/contest-2016/README.md](docs/contest-2016/README.md) e [docs/contest-2016/index.html](docs/contest-2016/index.html).

Os cenários fixos deste repositório usam Londres, Hannover e Clausthal. Cada simulação dura 500 passos no modo original e 1000 no contínuo. A configuração aleatória da competição usa Londres, Hannover e San Francisco.

### Time A — Equipe Cooperativa JaCaMo (`timeA` / `jcmTeam`)
* **O que se esperava e suas limitações em 2016 ([scenario1.jcm](scenario1.jcm)):** demonstrar a viabilidade de ponta a ponta da coordenação entre Jason, CArtAgO e Moise. Os 16 veículos autenticavam e assumiam seus papéis, e seguiam uma receita estática no código (comprar insumos e ferramentas, montar um `material3` em `workshop1`, entregar um `pricedJob` e entrar em espera passiva com `!skip_forever`), sem recarga autônoma de bateria. No código preservado, porém, o plano `runCar` vai para `workshop1` e espera os ajudantes em `workshop2`, de modo que a montagem nunca começa: no teste de dezembro de 2026, o carro `vehicle13` passou 474 passos da primeira simulação nesse aguardo, sem nenhum `assemble(material3)` nem entrega. O estado do código usado na demonstração ao vivo de 17/06/2016 não foi recuperado.
* **Como ficou em 2026 ([conf/team-g1/continuous.jcm](conf/team-g1/continuous.jcm) via `-Pcontinuous`):** todos os **16 veículos** trabalham ativamente do passo 0 ao passo 1000 divididos em **4 esquadrões autônomos**, escolhendo pedidos em tempo real sem colisão, decompondo receitas (`material1`, `material2` e `material3`), desviando de lojas com preços abusivos, recarregando baterias preventivamente, acionando guincho (`call_breakdown_service`) e sincronizando montagens cooperativas sem perda de passo.

### Time B — Oponente Base em Java (`timeB` / `javaTeam`)
* **O que se esperava e suas limitações em 2016 ([javaagentsconfig.xml](conf/team-g1/javaagentsconfig.xml)):** pacote de referência fornecido pelos organizadores ([SimpleAgent.java](src/massim/javaagents/agents/SimpleAgent.java)) para preencher as 16 conexões adversárias exigidas pelo servidor (`32/32` agentes autenticados). Dentro de suas limitações originais, `SimpleAgent` apenas autentica, registra percepções e envia `skip` a cada passo — **permanecendo imóvel no mapa** (salvo quando alimentado por roteiros manuais em `conf/team-g1/actionconf/`), além de em 2016 criar indevidamente 15 arquivos vazios dentro da pasta `conf/` a cada partida.
* **Como ficou em 2026:** teve sua infraestrutura totalmente saneada (conversão para UTF-8, remoção de construtores depreciados, correção de caminho padrão em `AgentsInterpreter` e fim da criação de arquivos em `conf/`), mantendo deliberadamente seu comportamento passivo (`skip`) como oponente de validação. **Importante:** para assistir a uma disputa competitiva real entre dois times ativos no mapa, é necessário implementar ou conectar uma estratégia de decisão própria no Time B.

---

## Como Executar

Executar os comandos a partir da raiz do repositório. O Gradle usa um **JDK 21 instalado** para o toolchain. O Wrapper baixa o Gradle no primeiro uso, se a distribuição ainda estiver ausente do cache. No PowerShell, usar `./gradlew.bat` em vez de `./gradlew`. Os dois times abrem consoles gráficos por padrão. A execução integrada abaixo usa Linux ou WSL com Bash, `xvfb-run`, `xauth` e `setsid`, além de `python3` no modo `--web`. O modo `--monitor` exige uma sessão gráfica acessível.

O mesmo clone pode ser atualizado no Windows ou no Linux com `git pull --ff-only`. Para validar a compilação após uma atualização, usar `./gradlew.bat classes` no Windows ou `./gradlew classes` no Linux.

Os comandos de instalação e a configuração do Java estão no [guia para Windows e Ubuntu](docs/installation.md).

Os XMLs incluem contas de teste. Executar o MASSim em máquina ou rede de testes, com acesso externo às portas de simulação e RMI restringido. O monitor web escuta em `127.0.0.1`.

### Execução Integrada em 1 Comando (Com Limpeza Automática)
O script [tools/smoke-test.sh](tools/smoke-test.sh) compila e executa a partida em uma pasta temporária. A partida inicia após 32 autenticações. Ao sair, o script encerra os processos que iniciou e remove a pasta da execução. Usar `--keep` para preservar essa pasta com logs, XMLs e cache:

```bash
./tools/smoke-test.sh                         # Validação rápida sem janelas (modo 2016)
./tools/smoke-test.sh --web                   # Mapa ao vivo no navegador (modo 2016)
./tools/smoke-test.sh --monitor               # Monitor desktop Swing original de 2016
./tools/smoke-test.sh --continuous --web      # 4 esquadrões contínuos no navegador (2026)
./tools/smoke-test.sh --continuous --monitor  # 4 esquadrões contínuos no monitor desktop
```

Na execução integrada, o botão **`Encerrar e Limpar`** no monitor desktop ou **`Encerrar e Limpar Tudo`** no navegador encerra a execução. O modo sem monitor observa a partida por 40 segundos após o início, ou pelo tempo de `--wait=N`. O modo web aceita `--port=N` para trocar a porta local `8765`.

### Execução Passo a Passo da Competição (Terminais Separados)
Os passos abaixo funcionam no Windows nativo e no Linux. Usar um terminal por linha, com a raiz do repositório como diretório de trabalho.

| Processo | Windows (PowerShell) | Linux (Bash) |
|---|---|---|
| Servidor MASSim | `./gradlew.bat server -Pcontinuous` | `./gradlew server -Pcontinuous` |
| Time A (JaCaMo/Jason) | `./gradlew.bat timeA -Pcontinuous` | `./gradlew timeA -Pcontinuous` |
| Time B (Java) | `./gradlew.bat timeB` | `./gradlew timeB` |
| Monitor desktop (após a largada) | `./gradlew.bat monitor` | `./gradlew monitor` |

Para executar o cenário original, omitir `-Pcontinuous` nas duas primeiras linhas. Após iniciar os dois times, aguardar as 32 autenticações e pressionar **Enter** no terminal do servidor. O monitor web também pode acompanhar uma partida manual no Windows ou Linux. Com Python 3, executar `python tools/web-monitor.py 8765 xmls` em outro terminal (`python3` no Linux) e abrir `http://127.0.0.1:8765` no navegador.

1. **Sincronismo de largada:** subir o `timeA` antes do `timeB` não gera vantagem para nenhum lado — o servidor mantém todos os veículos em espera até que os 32 agentes estejam autenticados e a tecla **`Enter`** seja pressionada no **Terminal 1** (disparando o passo 0 simultaneamente para ambos).
2. **Abertura do monitor desktop:** aguardar o primeiro passo no console do servidor antes de abrir o monitor. Antes disso, o `GraphMonitor` legado pode lançar `NullPointerException` porque o mundo ainda não está disponível no RMI.
   Ao final de cada uma das 3 simulações, o vencedor oficial (`Winner of ... : A` ou `B`) é impresso no console do **Terminal 1**.

> **Limpeza da execução manual:** encerrar os processos nos respectivos terminais e executar `./gradlew.bat clean` no Windows ou `./gradlew clean` no Linux. `./tools/clean.sh` também pode ser usado no Linux. O botão dos monitores iniciados manualmente fecha apenas o respectivo monitor.

### Comandos de Build (Gradle Wrapper e Apache Ant)

| Gradle Wrapper (Recomendado) | Apache Ant ([build.xml](build.xml)) | Descrição |
|---|---|---|
| `./gradlew server` *(ou `-Pcontinuous`)* | `ant server` | Inicia o servidor MASSim `1.3.2` (`2016-complete-3sims.xml` por padrão, `2016-continuous-3sims.xml` com `-Pcontinuous`, ou `-Pconf=conf/tournament-2016-random/2016-r-random-conf.xml`). |
| `./gradlew timeA` *(ou `jcmTeam`)* | `ant jcm-team` | Compila os fontes e inicia o Time A em JaCaMo/Jason (`-Pcontinuous` ativa os 4 esquadrões contínuos). |
| `./gradlew timeB` *(ou `javaTeam`)* | `ant java-team` | Compila os fontes e inicia o Time B em Java (`SimpleAgent`). |
| `./gradlew monitor` | `ant monitor` | Abre o monitor gráfico desktop conectado via RMI em `localhost:1099` (executar após o `Enter` no servidor). |
| `./gradlew clean` | `ant clean` | Remove classes compiladas e artefatos de execução preservando `log/.gitkeep`. |

### Compilação Isolada e Execução pela IDE
* **Apenas validar compilação Java sem gerar arquivos no projeto:**
  ```bash
  mapc_build_dir=$(mktemp -d)
  find src -name '*.java' -print0 | xargs -0 javac -encoding UTF-8 -cp 'lib/*' -d "$mapc_build_dir"
  rm -rf "$mapc_build_dir"
  ```
* **Pela IDE:** o projeto pode ser importado como projeto Gradle (Java 21, UTF-8) ou configurado com `src/` como pasta de fontes e `lib/*` no classpath, definindo a raiz do repositório como diretório de trabalho para executar [StartServer.java](src/util/StartServer.java), [StartTeams.java](src/util/StartTeams.java) e [StartMonitor.java](src/util/StartMonitor.java).

---

## Estrutura do Projeto

Primeiro as pastas de primeiro nível em ordem alfabética, seguidas de todos os arquivos da raiz em ordem alfabética:

```text
mapc/
|-- conf/                   Configurações de simulação do servidor, cenários e times
|-- control/                Estado atual do projeto (STATUS.md) e histórico de mudanças (historico.md)
|-- gradle/                 Arquivos internos de suporte do Gradle Wrapper (8.10.2)
|-- lib/                    Bibliotecas JAR locais (MASSim 1.3.2, eismassim 2.8, EIS 0.3, JaCaMo 0.4c)
|-- log/                    Diretório de saída dos logs de execução (mantido via .gitkeep)
|-- osm/                    Mapas geográficos OpenStreetMap (.osm.pbf) das quatro cidades do torneio
|-- docs/                  História de origem, arquitetura JaCaMo, artigos e acervo oficial de 2016
|-- src/                    Código-fonte Java, planos AgentSpeak/Jason e especificações Moise
|-- tools/                  Automação de testes (smoke-test.sh), monitor web e script de limpeza (clean.sh)
|-- .gitattributes          Regras de normalização de fim de linha e atributos do Git
|-- .gitignore              Lista de diretórios e artefatos temporários de execução ignorados pelo Git
|-- AGENTS.md               Instruções operacionais para agentes de inteligência artificial
|-- CLAUDE.md               Redirecionamento de instruções do Claude Code para AGENTS.md
|-- LICENSE                 Licença GNU General Public License v3.0
|-- README.md               Apresentação do projeto, contexto histórico, guia de execução e estrutura
|-- build.gradle            Script principal de build, toolchain Java 21 e tarefas (server, timeA, timeB, monitor)
|-- build.xml               Script alternativo de build e execução via Apache Ant
|-- eismassimconfig.xml     Configuração das conexões TCP/XML entre as 32 entidades EIS e o servidor
|-- gradlew                 Executável do Gradle Wrapper para Linux e macOS
|-- gradlew.bat             Executável do Gradle Wrapper para Windows
|-- logging.properties      Configuração de formato e saída de logs da plataforma Jason
|-- scenario1.jcm           Arquivo de projeto JaCaMo da equipe original de 2016
`-- settings.gradle         Definição do nome raiz do projeto no Gradle
```

### Caminhos Obrigatórios na Raiz
As bibliotecas compiladas da competição procuram caminhos fixos relativos ao diretório de execução; por isso, estes itens devem permanecer na raiz:
* `conf/`: referenciada pelos inicializadores, scripts de build e resolução interna de DTDs/entidades XML do servidor MASSim;
* `lib/`: repositório local de JARs consumido pelo Gradle e pelo Ant;
* `log/`: destino exigido pelo `FileHandler` configurado em `logging.properties` (que não cria a pasta quando ausente);
* `osm/`: lida diretamente por `GraphHopperManager` (`osm/<cidade>.osm.pbf`);
* `eismassimconfig.xml`, `logging.properties` e `scenario1.jcm`: nomes padrão carregados automaticamente pelo `eismassim`, pelo Jason e pelo lançador JaCaMo.

---

## Como contribuir

1. Ler o [estado do projeto](control/STATUS.md) e o [guia de instalação](docs/installation.md).
2. Rodar `./tools/smoke-test.sh` antes e depois da mudança e conferir que a partida chega ao fim.
3. Mudanças na estratégia dos agentes também atualizam a [documentação de arquitetura](docs/architecture/README.md).
4. Não alterar o servidor oficial MASSim nem os mapas, que vêm da competição de 2016.
5. Descrever no pedido de mudança o que mudou e como foi testado.

## Documentação

A pasta [`docs/`](docs/README.md) reúne os guias e o acervo do projeto.

| Assunto | Conteúdo |
|---|---|
| [Instalação e execução](docs/installation.md) | Dependências, compilação, partida e atualização no Windows nativo e no Ubuntu. |
| [Arquitetura com JaCaMo](docs/architecture/README.md) | Como Jason, AgentSpeak, CArtAgO, EIS e Moise se integram, com exemplos e links para o código. |
| [História e evolução](docs/origin-story/README.md) | Origem na USP, retomada do projeto dez anos depois, operação dos quatro esquadrões e [propostas para competir melhor](docs/origin-story/04-operacao-continua-e-sincronia-2026.md#evolução-competitiva). |
| [Regras e resultados do MAPC 2016](docs/contest-2016/README.md) · [Portal HTML](docs/contest-2016/index.html) | Regras do cenário City, ações dos veículos, pontuação, resultados e documentos oficiais. |
| [Acervo de 2016](docs/origin-story/artifacts-2016/README.md) | Exemplos de especificações Moise usados como referência na disciplina. |
| [Artigos](docs/papers/) | Análise do torneio de 2016 e prefácio do material preliminar. |
| [Amostra de percepções](docs/percepts/percepts.txt) | Exemplo dos dados recebidos pelos agentes durante a simulação. |

O [histórico de alterações](control/historico.md) registra a evolução do repositório.

---

## Referências

AHLBRECHT, Tobias; DIX, Jürgen; FIEKAS, Niklas. Multi-Agent Programming Contest 2016. **International Journal of Agent-Oriented Software Engineering**, Olney, v. 6, n. 1, p. 58-85, 2018. Pré-impressão arquivada em: `docs/papers/mapc2016.pdf`.

BEHRENS, Tristan M.; DASTANI, Mehdi; DIX, Jürgen; HÜBNER, Jomi F.; NOVÁK, Peter. An interface for agent-environment interaction. In: INTERNATIONAL WORKSHOP ON PROGRAMMING MULTI-AGENT SYSTEMS (ProMAS), 8., 2010, Toronto. **Revised Selected Papers** [...]. Berlin: Springer, 2011. p. 139-158.

BOISSIER, Olivier; BORDINI, Rafael H.; HÜBNER, Jomi F.; RICCI, Alessandro; SANTI, Andrea. Multi-agent oriented programming with JaCaMo. **Science of Computer Programming**, Amsterdam, v. 78, n. 6, p. 747-761, jun. 2013.

BORDINI, Rafael H.; HÜBNER, Jomi F.; WOOLDRIDGE, Michael. **Programming multi-agent systems in AgentSpeak using Jason**. Chichester: John Wiley & Sons, 2007.

HÜBNER, Jomi F.; SICHMAN, Jaime Simão; BOISSIER, Olivier. Developing organised multiagent systems using the MOISE+ model: programming issues at the system and agent levels. **International Journal of Agent-Oriented Software Engineering**, Olney, v. 1, n. 3/4, p. 370-395, 2007.

RICCI, Alessandro; PIUNTI, Michele; VIROLI, Mirko. Environment programming in multi-agent systems: an artifact-based perspective. **Autonomous Agents and Multi-Agent Systems**, Dordrecht, v. 23, n. 2, p. 158-192, set. 2011.

---

## Licença

Distribuído sob a licença GNU General Public License v3.0. Detalhes em [LICENSE](LICENSE).
