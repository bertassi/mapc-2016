# Capítulo 2 — Dez Anos Depois: Evolução Tecnológica e Escolhas Arquiteturais (2016 vs. 2026)

## A Diretriz do Resgate: Autenticidade de 2016 sobre Engenharia de 2026

Ao reabrir o repositório `mapc-g1-pcs5703` em dezembro de 2026, a primeira decisão de engenharia foi responder a um dilema central: **convinha atualizar indiscriminadamente todas as bibliotecas para suas versões de 2026 ou congelar tudo como estava em 2016?**

Nenhuma das duas respostas extremas funcionaria:
* **Congelar o ambiente de execução de 2016** obrigaria o desenvolvedor a instalar versões obsoletas do JDK 8, lidar com falhas de codificação de caracteres, conviver com bugs já conhecidos do simulador preliminar de janeiro de 2016 e executar passos manuais quebrados no Apache Ant.
* **Atualizar cegamente o simulador ou o padrão EIS** para edições recentes (`massim_2022` ou `eis-0.7`) destruiria o projeto, pois o cenário logístico urbano *City* de 2016 deixou de existir nas edições posteriores do torneio e o protocolo de rede mudou completamente.

Adotou-se, portanto, uma **estratégia híbrida deliberada**: modernizar toda a camada de plataforma, compilação, automação e visualização (Java 21 LTS, UTF-8, Gradle Wrapper, HTTPS e testes automatizados), atualizar o motor da competição até o lançamento final oficial da própria geração de 2016 (`1.3.2` + `eismassim-2.8`) e preservar intacta a compatibilidade binária do protocolo de agentes (`JaCaMo 0.4c` + `EIS 0.3`).

```mermaid
flowchart TD
    subgraph EST2016["Fotografia Original (Meados de 2016)"]
        A1["Oracle JDK 8 + Apache Ant com falhas manuais"]
        A2["Arquivos ISO-8859-1 + construtores new Integer(String)"]
        A3["Simulador preliminar MASSim 1.0 + eismassim 2.7"]
        A4["Três mapas OSM + tiles HTTP bloqueados no monitor"]
        A5["JaCaMo 0.4c + Jason 1.4.2 + CArtAgO 2.x + Moise 0.8"]
    end

    subgraph EST2026["Arquitetura Saneada (Dezembro de 2026)"]
        B1["OpenJDK 21 LTS (Toolchain fixado) + Gradle Wrapper 8.10.2"]
        B2["Código 100% UTF-8 + Integer.parseInt (zero avisos)"]
        B3["Motor oficial final MASSim 1.3.2 + eismassim 2.8"]
        B4["Quatro mapas OSM + patch HTTPS + Monitor Web Leaflet"]
        B5["JaCaMo 0.4c preservado sobre JVM 21 com 4 esquadrões contínuos"]
    end

    A1 -->|"Modernização de base"| B1
    A2 -->|"Padronização JEP 400"| B2
    A3 -->|"Upgrade na mesma geração 2016"| B3
    A4 -->|"Restauração cartográfica"| B4
    A5 -->|"Preservação de protocolo + evolução de planos"| B5
```

---

## 1. Java 8 vs. Java 21 LTS: O Que Mudou nos Pontos Relevantes para Este Projeto

Entre o **Java 8** (lançado em 2014 e usado pela equipe em 2016) e o **Java 21 LTS** (plataforma de suporte estendido adotada no resgate), a linguagem e a máquina virtual passaram por transformações profundas. Sem entrar em recursos sintáticos que o código legado não utiliza, cinco mudanças estruturais entre o Java 8 e o Java 21 afetam diretamente a compilação e a execução deste sistema multiagentes:

```mermaid
flowchart TD
    CMP["Impactos Diretos da Migração: Java 8 para Java 21 LTS"]
    J1["1. Codificação Padrão: Dependente do SO (Java 8) vs. UTF-8 Universal (Java 21 - JEP 400)"]
    J2["2. Construtores Wrapper: new Integer Permitido (Java 8) vs. Marcado para Remoção (Java 21)"]
    J3["3. Internos da JVM: Classpath Aberto (Java 8) vs. Encapsulamento Forte de Módulos (Java 21)"]
    J4["4. Coleta de Lixo e Latência: Parallel GC Padrão (Java 8) vs. G1GC Maduro de Baixa Pausa (Java 21)"]
    J5["5. Reprodutibilidade: Vinculada ao JAVA_HOME Local (Java 8) vs. Java Toolchains (Java 21)"]

    CMP --> J1
    CMP --> J2
    CMP --> J3
    CMP --> J4
    CMP --> J5
```

1. **Codificação de caracteres padrão (`ISO-8859-1`/SO vs. UTF-8 universal — JEP 400):** no Java 8, tanto o compilador `javac` quanto leitores como `FileReader` herdavam a codificação padrão do sistema operacional. A partir do JDK 18 (consolidado no Java 21 LTS), a plataforma adotou **UTF-8 como padrão único em qualquer sistema operacional**. Por isso, os fontes acentuados em `ISO-8859-1` de 2016 falhavam imediatamente ao compilar no Java 21 e truncavam mensagens nos logs até serem integralmente convertidos para UTF-8.
2. **Deprecação terminal de construtores primitivos (`new Integer`):** em 2016 era comum escrever `new Integer(texto)`. No Java 21, esses construtores em tipos empacotados (`Integer`, `Long`, `Double`) estão marcados com `@Deprecated(forRemoval=true)` por desperdiçarem alocações na memória *heap*. Substituí-los por `Integer.parseInt(...)` eliminou todos os avisos de remoção futura no código do projeto.
3. **Encapsulamento forte da plataforma (Sistema de Módulos Jigsaw / JEP 403):** enquanto o Java 8 permitia acesso irrestrito via reflexão a pacotes internos da JDK, o Java 17+ e o Java 21 bloquearam esse acesso por padrão. A validação prática comprovou uma boa notícia: nem o servidor MASSim `1.3.2`, nem o GraphHopper `0.4.1`, nem o JaCaMo `0.4c` dependem de reflexão ilegal em módulos internos fechados, permitindo execução limpa sem argumentos `--add-opens`.
4. **Coleta de lixo e previsibilidade de tempo real (Parallel GC vs. G1GC aprimorado):** no MAPC 2016, o servidor concede uma janela rígida de tempo por passo (tipicamente 4 segundos no torneio oficial ou ~140–300 ms em simulações locais aceleradas) para que 32 agentes percebam a cidade, deliberem e enviem ações TCP. O coletor padrão do Java 21 (**G1GC** com melhorias contínuas de pausa curta) reduz travamentos por coleta de memória quando servidor, roteador GraphHopper e 32 agentes rodam juntos na mesma máquina.
5. **Seleção determinística de compilador e runtime (*Java Toolchains*):** combinada ao Gradle moderno, a especificação explícita de `JavaLanguageVersion.of(21)` garante que qualquer desenvolvedor compile e execute o bytecode sob as mesmas garantias da versão 21 LTS.

---

## 2. Do Apache Ant ao Gradle Wrapper: Por Que Migrar (e Por Que Não Ant Novo nem Maven)?

Em 2016, o projeto utilizava exclusivamente o arquivo `build.xml` do **Apache Ant**. Ao modernizar a engenharia do repositório em 2026, foram avaliados três caminhos possíveis antes de adotar o **Gradle Wrapper (`./gradlew`)** como ferramenta principal (mantendo o `build.xml` corrigido apenas por compatibilidade histórica):

```mermaid
flowchart TD
    Q["Escolha da Ferramenta de Build e Execução em 2026"]
    ANT["Opção A: Atualizar apenas o Apache Ant"]
    MVN["Opção B: Migrar para Apache Maven (pom.xml)"]
    GRD["Opção C (Escolhida): Gradle Wrapper 8.10.2 (build.gradle)"]

    Q --> ANT
    Q --> MVN
    Q --> GRD

    ANT --> R1["Descartada como principal: Ant exige instalação prévia no SO, não possui Wrapper nativo e usa XML imperativo frágil"]
    MVN --> R2["Descartada: Maven exige artefatos em repositórios remotos; dezenas de JARs acadêmicos em lib/ nunca estiveram no Maven Central"]
    GRD --> R3["Adotada: zero instalação prévia (só JDK), lê lib/*.jar em 1 linha, fixa Toolchain Java 21 e é o padrão atual do JaCaMo"]
```

* **O Apache Ant foi descontinuado?** **Não.** O Apache Ant continua recebendo atualizações de manutenção pela Apache Software Foundation. Porém, o Ant pertence à primeira geração de ferramentas Java: não possui gerenciamento declarativo de *toolchains*, **não vem instalado por padrão** nas distribuições Linux atuais (exigindo instalação manual pelo usuário) e obriga o autor a programar cada etapa imperativamente em XML — foi justamente esse modelo manual que gerou os defeitos originais do `build.xml` de 2016 (esquecer de criar a pasta `bin/`, passar a string literal `${debug}` quando vazia e apagar o arquivo `.gitkeep` no `clean`).
* **Por que não usar o Apache Maven?** O Maven trabalha sob a premissa de que toda biblioteca externa possui coordenadas publicadas em um repositório remoto como o *Maven Central*. Neste projeto, a pasta `lib/` reúne dezenas de artefatos acadêmicos específicos de 2014–2016 (`agentcontest-2016-1.3.2.jar`, `eismassim-2.8.jar`, `apltk-0.1.jar`, `jacamo.jar` `0.4c`, `c4jason.jar`, `moise.jar`) que jamais foram publicados no Maven Central. Adotar Maven exigiria usar `<scope>system</scope>` (recurso depreciado pelo próprio Maven) ou obrigar cada usuário a rodar scripts manuais de `mvn install:install-file` antes de compilar.
* **Critérios para adoção do Gradle Wrapper (`./gradlew`)**
  1. **Execução imediata sem instalar nada além do Java:** o script `./gradlew` versionado na raiz baixa e isola automaticamente a versão exata do Gradle (`8.10.2`) no primeiro uso, que precisa de acesso à internet e de um JDK 21 instalado ([guia de instalação](../installation.md)).
  2. **Suporte nativo a bibliotecas locais (`fileTree`):** uma única linha (`implementation fileTree(dir: 'lib', include: ['*.jar'], exclude: ['*-sources.jar'])`) incorpora todo o acervo histórico com elegância.
  3. **Tarefas intuitivas de domínio:** permitiu expor tarefas claras e parametrizáveis como `./gradlew server`, `./gradlew timeA`, `./gradlew timeB`, `./gradlew monitor` e `./gradlew clean` (com `-Pcontinuous` em `server` e `timeA`).
  4. **Alinhamento com a comunidade:** a própria plataforma JaCaMo moderna abandonou o Ant e adotou o Gradle como sistema oficial de projetos, como mostram o repositório oficial [jacamo-lang/jacamo](https://github.com/jacamo-lang/jacamo) (com [`build.gradle`](https://github.com/jacamo-lang/jacamo/blob/master/build.gradle) e [`gradlew`](https://github.com/jacamo-lang/jacamo/blob/master/gradlew) na raiz), a ferramenta de linha de comando [jacamo-lang/jacamo-cli](https://github.com/jacamo-lang/jacamo-cli) e o site oficial [jacamo-lang.github.io](https://jacamo-lang.github.io/).

---

## 3. Codificação de Caracteres e Saneamento do Código Próprio (`ISO-8859-1` → `UTF-8`)

Todos os arquivos `.java` e `.asl` escritos em 2016 estavam salvos em `ISO-8859-1` (Latin-1). Em 2026, todos os fontes foram convertidos sem perda para **UTF-8**, com declaração explícita `options.encoding = 'UTF-8'` no Gradle e `encoding="UTF-8"` no Ant. Com isso, tanto a compilação sob `-Xlint:removal` quanto a leitura acentuada nos consoles e arquivos de log passaram a operar sem erros nem caracteres corrompidos.

---

## 4. Servidor MASSim (`1.0` → `1.3.2`) e Interface EIS (`2.7` → `2.8`)

O repositório de junho de 2016 guardava o pacote preliminar `agentcontest-2016-1.0.jar` (de janeiro de 2016) e `eismassim-2.7.jar`, lançados meses antes da competição oficial de setembro. Cruzando o histórico oficial de versões dos organizadores (`docs/contest-2016/documents/CHANGELOG`), constatou-se que aquela versão preliminar continha falhas severas de regras corrigidas até o torneio:
* na versão `1.0`, um item recém-montado não era entregue ao inventário do agente montador, itens já entregues não podiam ser recuperados de armazéns, ferramentas compradas não recebiam o reembolso regulamentar de 70% ao fim da partida e a ação de guincho (`call_breakdown_service`) falhava no `eismassim-2.7` como *"not supported by entity"*.

A pasta `lib/` foi atualizada para o par final oficial do campeonato — **`agentcontest-2016-1.3.2.jar`** e **`eismassim-2.8.jar`** (acompanhados dos respectivos `-sources.jar` para inspeção técnica) — mantendo **`eis-0.3.jar`** congelado porque versões posteriores do padrão EIS alteraram assinaturas binárias exigidas pelo `eismassim-2.8`.

---

## 5. Mapas Geográficos e Roteamento Urbano: Como Funciona Aqui e Como Usar em Outros Projetos

Um dos aspectos mais interessantes do cenário *City* é que os veículos terrestres não se movem em linha reta sobre um tabuleiro abstrato (apenas os drones voam em linha reta): carros, motos e caminhões trafegam sobre a **malha viária real** de cidades como Londres, Hannover, Clausthal e San Francisco. Essa arquitetura separa claramente **cálculo matemático de rotas** (no servidor) e **desenho visual do mapa** (nos monitores):

```mermaid
flowchart TD
    OSM[("Arquivo Binário Compactado (.osm.pbf em osm/)")]
    GH["Motor GraphHopper no Servidor MASSim"]
    GRAFO["Grafo Viário em Memória (Nós, Ruas, Mão de Direção e Distâncias)"]
    SIM["Simulador Move Veículos Passo a Passo (envia lat/lon aos agentes)"]
    TILES["Servidor HTTPS do OpenStreetMap (tile.openstreetmap.org)"]
    MON["Monitor Desktop (jxmapviewer2) ou Monitor Web (Leaflet)"]

    OSM -->|"Importação offline na abertura da partida"| GH
    GH --> GRAFO
    GRAFO -->|"Ação goto(destino) consulta menor caminho"| SIM
    SIM -->|"Coordenadas GPS atualizadas a cada turno"| MON
    TILES -->|"Download sob demanda de blocos PNG /{z}/{x}/{y}.png"| MON
```

### Como foi incorporado e restaurado neste projeto
1. **Roteamento offline no servidor (`osm/*.osm.pbf` + GraphHopper `0.4.1`):** na pasta `osm/` ficam os extratos vetoriais do OpenStreetMap no formato binário *Protocolbuffer* (`.osm.pbf`). Ao iniciar uma simulação, o `GraphHopperManager` do servidor lê o arquivo da cidade escolhida, constrói em cache o grafo dirigido das vias transitáveis e calcula as rotas reais sempre que um veículo terrestre executa `goto(...)`. Em 2026, a coleção foi completada com o quarto mapa oficial do torneio (`sanfrancisco.osm.pbf`) e manteve-se o `graphhopper-0.4.1.jar` porque o servidor `1.3.2` invoca diretamente sua classe interna `LevelGraphStorage`.
2. **Renderização visual nos monitores (Desktop e Web):** os monitores recebem apenas a latitude e a longitude de cada veículo e instalação; para desenhar as ruas ao fundo, baixam imagens quadradas de 256×256 pixels (*tiles*) da internet. Como o `jxmapviewer2` de 2015 buscava `http://tile.openstreetmap.org` sem suporte ao redirecionamento obrigatório para `https://` imposto anos depois, criou-se a classe de sobreposição `src/org/jxmapviewer/OSMTileFactoryInfo.java` apontando diretamente para HTTPS, além do monitor web moderno `tools/web-monitor.py` baseado em **Leaflet**.

### Como aplicar essa mesma arquitetura em novos projetos
Para incorporar mapas reais e cálculo de rotas urbanas em qualquer novo simulador, jogo logístico ou aplicação corporativa hoje, a receita moderna segue exatamente o mesmo princípio desacoplado em três passos:
1. **Obter a malha viária aberta (`.osm.pbf`):** é possível baixar gratuitamente o recorte atualizado do país, estado ou cidade desejada em portais de extração do OpenStreetMap como **Geofabrik Download Server** ou **BBBike Extracts**.
2. **Subir um motor de roteamento sobre o `.osm.pbf`:** em Java (ou como microsserviço HTTP REST), pode-se utilizar o **GraphHopper Routing Engine** atual (versões `9.x+`, em `github.com/graphhopper/graphhopper`) ou o **OSRM (*Open Source Routing Machine*)** em C++/Docker. Uma vez apontado para o arquivo `.osm.pbf`, o motor gera o grafo roteável local e responde consultas de rota, distância, tempo estimado e lista de coordenadas intermediárias (*waypoints*) em milissegundos, sem depender de APIs pagas.
3. **Exibir os agentes ou veículos em tempo real no navegador:** no frontend web, podem ser utilizadas bibliotecas leves como **Leaflet** (para *tiles* raster PNG do OpenStreetMap) ou **MapLibre GL JS** (para mapas vetoriais acelerados por GPU), atualizando apenas os marcadores `(lat, lon)` via WebSocket ou HTTP JSON — exatamente como implementado em `tools/web-monitor.py`.

---

## 6. Plataforma JaCaMo: Panorama Atual na Internet e Por Que a Versão `0.4c` Foi Mantida

O **JaCaMo** não é uma biblioteca comum: é um meta-modelo de engenharia de software orientada a agentes que costura nativamente três dimensões ortogonais — agentes cognitivos BDI (**Jason**), ambientes baseados em artefatos (**CArtAgO**) e organizações normativas (**Moise**) (BOISSIER et al., 2013; BOISSIER et al., 2020).

```mermaid
flowchart TD
    ECO["Panorama de Plataformas Multiagentes em 2026"]
    JCM_MOD["JaCaMo Moderno (1.2 / 1.3+ com Jason 3.x, CArtAgO 3.x e Gradle)"]
    OUTRAS["Outras Plataformas: JADE, SARL, ASTRA (JVM) e SPADE / Mesa (Python)"]
    JCM_2016["JaCaMo 0.4c no Projeto MAPC 2016 (Sobre OpenJDK 21)"]

    ECO --> JCM_MOD
    ECO --> OUTRAS
    ECO --> JCM_2016

    JCM_MOD -->|"Ideal para projetos novos do zero"| NOVO["Sintaxe $jacamo nova e CArtAgO 3"]
    JCM_2016 -->|"Escolhido para este repositório"| MOT["Compatibilidade binária total com eis-0.3, eismassim-2.8 e código histórico de 2016"]
```

### Existem versões mais recentes e alternativas na internet?
**Sim.** A plataforma JaCaMo permanece ativa e mantida pela comunidade internacional (com forte participação brasileira na UFSC, USP e PUCRS) em seu repositório oficial no GitHub (`github.com/jacamo-lang/jacamo`):
* **JaCaMo moderno (`1.2` / `1.3+`):** integra **Jason `3.2+`**, **CArtAgO `3.x`** e **Moise** atualizados, utiliza Gradle nativamente, suporta execução em contêineres Docker, inspetores web e integração com microsserviços e *Large Language Models*.
* **Outras plataformas multiagentes relevantes:** no ecossistema Java/JVM destacam-se historicamente o **JADE** (focado em comunicação FIPA, sem raciocínio BDI nativo), o **ASTRA** e a linguagem **SARL**; já no ecossistema Python destacam-se o **SPADE** (agentes assíncronos via XMPP, inclusive com extensão `spade-bdi`) e o **Mesa** (voltado a simulação baseada em agentes, embora mais próximo de modelagem estatística do que de coordenação BDI normativa). No próprio MAPC 2016, equipes competiram usando Python, C++ e JIAC, mas a equipe campeã (**PUCRS**) venceu utilizando justamente **JaCaMo**.

### Por que o JaCaMo `0.4c` foi mantido neste projeto em 2026?
Optou-se deliberadamente por preservar os JARs de 2015 (`jacamo.jar` `0.4c`, `jason.jar` `1.4.2`, `cartago.jar`, `c4jason.jar` e `moise.jar` `0.8`) rodando sobre a JVM 21 por três motivos técnicos concretos:
1. **Acoplamento binário com a ponte oficial da competição:** a classe `EISArtifact.java` conecta as anotações e classes internas do CArtAgO 2 diretamente aos pacotes de `eis-0.3.jar` e `eismassim-2.8.jar`. Migrar para JaCaMo `1.3` / CArtAgO `3.x` exigiria reescrever pacotes, assinaturas de artefatos e templates internos (`$jacamoJar` passou a se chamar `$jacamo` nas versões recentes).
2. **Preservação lado a lado da história de 2016:** manter a versão `0.4c` permite executar sem nenhuma alteração tanto o cenário original apresentado na Poli-USP em junho de 2016 (`scenario1.jcm`) quanto a nova arquitetura de quatro esquadrões contínuos de 2026 (`conf/team-g1/continuous.jcm`).
3. **Estabilidade comprovada no Java 21:** uma vez corrigidos o dreno da fila de percepções no `EISArtifact` e o controle de intenções nos planos `.asl`, o JaCaMo `0.4c` executou partidas inteiras de 1000 passos no OpenJDK 21 com zero erros de runtime e excelente desempenho.

---

## 7. Oponente Java (Time B): Saneamento e Escopo

O Time B (`src/massim/javaagents/` sobre `apltk-0.1.jar`) foi mantido na sua função original de oponente leve para completar as 16 conexões adversárias exigidas pelo servidor MASSim. Em 2026, seus defeitos colaterais foram limpos — convertendo os fontes para UTF-8, removendo `new Integer(String)`, ajustando o caminho padrão de `AgentsInterpreter.java` para `./conf/team-g1/javaagentsconfig.xml` e impedindo `SimpleAgent.java` de criar 15 arquivos vazios em `conf/team-g1/actionconf/` a cada execução. Como documentado no `README.md`, por executar apenas `skip` quando não há roteiros pré-gravados, o Time B funciona como oponente de validação do ambiente.

---

## Referências

AHLBRECHT, Tobias; DIX, Jürgen; FIEKAS, Niklas. Multi-Agent Programming Contest 2016. **International Journal of Agent-Oriented Software Engineering**, Olney, v. 6, n. 1, p. 58-85, 2018. Pré-impressão arquivada em: `docs/papers/mapc2016.pdf`.

BEHRENS, Tristan M.; DASTANI, Mehdi; DIX, Jürgen; HÜBNER, Jomi F.; NOVÁK, Peter. An interface for agent-environment interaction. In: INTERNATIONAL WORKSHOP ON PROGRAMMING MULTI-AGENT SYSTEMS (ProMAS), 8., 2010, Toronto. **Revised Selected Papers** [...]. Berlin: Springer, 2011. p. 139-158.

BOISSIER, Olivier; BORDINI, Rafael H.; HÜBNER, Jomi F.; RICCI, Alessandro. **Multi-agent oriented programming: programming multi-agent systems using JaCaMo**. Cambridge: MIT Press, 2020.

BOISSIER, Olivier; BORDINI, Rafael H.; HÜBNER, Jomi F.; RICCI, Alessandro; SANTI, Andrea. Multi-agent oriented programming with JaCaMo. **Science of Computer Programming**, Amsterdam, v. 78, n. 6, p. 747-761, jun. 2013.

ORACLE CORPORATION. **JEP 400: UTF-8 by Default**. Redwood Shores: OpenJDK, 2021.
