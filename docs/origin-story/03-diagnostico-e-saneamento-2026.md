# Capítulo 3 — Diagnóstico e Saneamento Técnico da Plataforma (2026)

## Panorama dos Problemas Encontrados Após Uma Década

Antes de evoluir a inteligência coletiva dos veículos em dezembro de 2026, realizou-se uma auditoria técnica completa sobre o código herdado de 2016 tentando compilá-lo e executá-lo em um ambiente Linux moderno com **OpenJDK 21 LTS**. O diagnóstico revelou um conjunto de falhas distribuídas em quatro frentes distintas:

```mermaid
flowchart TD
    AUD["Diagnóstico Técnico da Base de 2016 em Ambiente de 2026"]
    F1["1. Build, Limpeza e Higiene de Repositório"]
    F2["2. Codificação de Caracteres e APIs Depreciadas no Java 21"]
    F3["3. Defeitos do Simulador Preliminar e dos XMLs de Cenário"]
    F4["4. Falhas Visuais e Gargalo de CPU no Monitor Gráfico de 2016"]

    AUD --> F1
    AUD --> F2
    AUD --> F3
    AUD --> F4

    F1 --> B1["Ant falhava em clone limpo por não criar bin/ e passava literal '${debug}'"]
    F1 --> B2["Limpeza apagava log/.gitkeep e SimpleAgent criava 15 arquivos em conf/"]
    F2 --> C1["29 erros de compilação UTF-8 e logs truncados por arquivos em ISO-8859-1"]
    F2 --> C2["Construtores new Integer(String) marcados para remoção e caminho quebrado em AgentsInterpreter"]
    F3 --> M1["Aviso 'Error in config.' por ausência de serviceTime/serviceFee e falta do mapa de San Francisco"]
    F3 --> M2["Bugs de montagem, reembolso e guincho no par preliminar MASSim 1.0 + eismassim 2.7"]
    F4 --> G1["Mapa em branco no GraphMonitor por redirecionamento HTTP para HTTPS recusado"]
    F4 --> G2["Lentidão severa por polling RMI infinito sem pausa e wait() sem bloco synchronized"]
```

---

## Análise Detalhada das Falhas e Soluções Aplicadas

### Falhas de Build, Limpeza e Higiene de Repositório

| Onde Ocorria | Sintoma Observado | Causa Raiz Identificada | Solução Implementada |
|---|---|---|---|
| `build.xml` (tarefas de compilação) | `ant compile` abortava em qualquer clone novo acusando inexistência do diretório `bin`. | O Git não versiona pastas vazias e a tarefa de inicialização não criava o diretório de saída nem declarava codificação. | Inclusão de `<mkdir dir="${build.dir}"/>`, fixação de `encoding="UTF-8"` e adição do **Gradle Wrapper 8.10.2** (`build.gradle`). |
| `build.xml` (inicialização do Time A) | Passava o texto literal `${debug}` como argumento para `JaCaMoLauncher`. | A propriedade `debug` era referenciada sem declaração prévia no cabeçalho do XML. | Declaração padrão vazia no Ant e leitura condicional da propriedade `-Pdebug` no Gradle. |
| `build.xml` e `.gitignore` | A limpeza removia `log/.gitkeep` (fazendo o `FileHandler` do Jason falhar na execução seguinte) e partidas deixavam `graphs/`, `xmls/` e `*.raw` rastreáveis. | Ausência de regra de exclusão para `.gitkeep` e `.gitignore` restrito apenas aos arquivos de `log/`. | Preservação explícita de `log/.gitkeep` tanto no Ant quanto no Gradle, criação de `tools/clean.sh` e expansão completa do `.gitignore`. |
| `SimpleAgent.java` (Time B) | Toda partida sujava a árvore versionada `conf/team-g1/actionconf/` com 15 arquivos vazios (`agentB2-1` a `agentB16-1`). | O método `createIO()` invocava `createNewFile()` incondicionalmente ao procurar roteiros opcionais de ações. | Condicionamento da leitura à existência prévia do arquivo (`if (actionconf.exists())`), eliminando escritas indevidas em `conf/`. |

### Incompatibilidades de Codificação e APIs no Java 21

| Onde Ocorria | Sintoma Observado | Causa Raiz Identificada | Solução Implementada |
|---|---|---|---|
| Arquivos `.java` e `.asl` | Compilação em Java 21 falhava com 29 erros `unmappable character for encoding UTF-8` e logs exibiam frases mutiladas como `Resultado da ltima ao`. | Fontes gravados em `ISO-8859-1` em 2016, incompatíveis com o padrão UTF-8 universal introduzido pelo JEP 400. | Conversão integral dos arquivos `.java` e `.asl` para `UTF-8` e validação da acentuação real nos logs de execução. |
| `Agent.java`, `SimpleAgent.java` e `EISArtifact.java` | Compilador emitia avisos de remoção iminente (`[removal] Integer(String) in Integer has been deprecated and marked for removal`). | Uso de construtores de empacotamento depreciados para exclusão futura da JVM. | Substituição por `Integer.parseInt(...)`, atingindo zero avisos sob `javac -Xlint:removal` e fixação de toolchain Java 21 no Gradle. |
| `AgentsInterpreter.java` | Construtor sem parâmetros falhava procurando `./javaagentsconfig.xml` na raiz do projeto. | Caminho padrão defasado após a organização das configurações em `conf/team-g1/`. | Correção do caminho padrão para `./conf/team-g1/javaagentsconfig.xml`. |
| `jacamo.jar` (`Config.store`) | Exceção não fatal `FileNotFoundException: ~/.jacamo/user.properties` na primeira abertura em máquina nova. | O JaCaMo `0.4c` tenta persistir propriedades de usuário sem criar antes a pasta `~/.jacamo`. | Pré-criação automática de diretório isolado no script de teste `tools/smoke-test.sh`. |

### Defeitos do Simulador Preliminar e da Configuração de Cenário

| Onde Ocorria | Sintoma Observado | Causa Raiz Identificada | Solução Implementada |
|---|---|---|---|
| `2016-complete-3sims.xml` | Servidor registrava `[ ERROR ] ## Error in config.` na abertura de cada simulação. | Inspeção de `MapSimulationConfiguration.java` revelou que `Integer.decode` lançava `NumberFormatException` pela omissão dos atributos `serviceTime` e `serviceFee`. | Inclusão dos parâmetros oficiais do torneio (`serviceTime="25" serviceFee="500"`) nas três simulações, zerando os erros de configuração. |
| `lib/` e `osm/` | Ausência de entrega correta em certas montagens, impossibilidade de recuperar itens armazenados, erro em `call_breakdown_service` e falta do mapa de San Francisco. | Presença da distribuição preliminar de janeiro de 2016 (`agentcontest-2016-1.0` e `eismassim-2.7`) e de apenas três mapas OSM. | Atualização para o lançamento final oficial de setembro de 2016 (`agentcontest-2016-1.3.2` e `eismassim-2.8`), inclusão de `osm/sanfrancisco.osm.pbf` e adição do cenário aleatório oficial em `conf/tournament-2016-random/`. |

### Problemas Gráficos e de Desempenho no Monitor de 2016

| Onde Ocorria | Sintoma Observado | Causa Raiz Identificada | Solução Implementada |
|---|---|---|---|
| `jxmapviewer2-2.0.jar` (`GraphMonitor`) | O monitor desktop original abria exibindo os veículos sobre um fundo cinza, sem desenhar as ruas da cidade. | A classe `OSMTileFactoryInfo` de 2015 requisitava `http://tile.openstreetmap.org`; o OpenStreetMap passou a exigir `https://` via redirecionamento `301`, que o `HttpURLConnection` do Java bloqueia por segurança entre protocolos distintos. | Criação de classe de sobreposição no classpath (`src/org/jxmapviewer/OSMTileFactoryInfo.java`) apontando diretamente para `https://tile.openstreetmap.org`, restaurando o download normal dos blocos PNG `256x256`. |
| `GraphMonitor.java` e `StartMonitor.java` | Abrir o monitor desktop deixava toda a simulação drasticamente mais lenta e consumia 100% de um núcleo de CPU; além disso, clicar na janela antes do início da partida gerava `NullPointerException` (`world is null`). | Dois defeitos no monitor oficial de 2016: `runMonitor()` consultava objetos RMI em um `while(true)` sem pausa, saturando o servidor, e `run()` chamava `wait()` fora de bloco `synchronized`. | Implementação da subclasse `ThrottledGraphMonitor` em `src/util/StartMonitor.java` limitando o polling RMI a intervalos saudáveis de `180 ms`, adição do botão `Encerrar e Limpar`, documentação da abertura após o `Enter` do servidor e criação da alternativa leve no navegador (`tools/web-monitor.py`). |

---

## Etapas de Restauração e Validação Automatizada

Nenhuma alteração foi acumulada às cegas: cada frente de saneamento só foi dada como encerrada após passar pela compilação limpa em Java 21 e por uma execução real ponta a ponta validada automaticamente.

```mermaid
flowchart TD
    P1["1. Diagnóstico Inicial em OpenJDK 21 e Arquivamento do Acervo Oficial de 2016"]
    P2["2. Saneamento de Higiene (.gitignore, log/.gitkeep, SimpleAgent) e Criação do smoke-test.sh"]
    P3["3. Correção do Apache Ant e Introdução do Gradle Wrapper 8.10.2 (server, timeA, timeB, monitor)"]
    P4["4. Conversão Integral para UTF-8 e Remoção de Construtores Depreciados (Zero Warnings)"]
    P5["5. Correção dos Parâmetros XML do Servidor e Incorporação dos 4 Mapas Oficiais OSM"]
    P6["6. Upgrade para Motor Oficial 1.3.2 + eismassim 2.8 e Restauração dos Monitores Desktop e Web"]

    P1 --> P2
    P2 --> P3
    P3 --> P4
    P4 --> P5
    P5 --> P6
```

Para tornar essa verificação reproduzível em menos de um minuto e sem deixar resíduos no repositório, o script [tools/smoke-test.sh](../../tools/smoke-test.sh) compila os fontes em diretório temporário isolado, levanta o servidor MASSim `1.3.2` e os 32 agentes sob tela virtual (`xvfb-run` no modo silencioso, ou com visualização ao vivo em `--web` e `--monitor`), confere a autenticação `32/32`, a adoção dos `16/16` papéis organizacionais no JaCaMo e a ausência total de erros de configuração, limpando todos os processos e logs temporários ao encerrar.

Com a fundação técnica restaurada e livre de falhas, abriu-se caminho para o passo mais ambicioso do resgate: transformar a prova de conceito de ciclo único de 2016 em uma equipe de operação contínua durante toda a partida — tema do [Capítulo 4](04-operacao-continua-e-sincronia-2026.md).

---

## Referências

AHLBRECHT, Tobias; DIX, Jürgen; FIEKAS, Niklas. Multi-Agent Programming Contest 2016. **International Journal of Agent-Oriented Software Engineering**, Olney, v. 6, n. 1, p. 58-85, 2018. Pré-impressão arquivada em: `docs/papers/mapc2016.pdf`.

CLAUSTHAL UNIVERSITY OF TECHNOLOGY. **Multi-Agent Programming Contest 2016: Scenario Description and Protocol Specification**. Clausthal-Zellerfeld: TU Clausthal, 2016. Documentos oficiais arquivados em: `docs/contest-2016/documents/`.

ORACLE CORPORATION. **JEP 400: UTF-8 by Default**. Redwood Shores: OpenJDK, 2021.
