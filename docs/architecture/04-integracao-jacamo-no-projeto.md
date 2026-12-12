# Capítulo 4 — JaCaMo Integrado: Topologia, Execução e Depuração

## Anatomia dos Arquivos de Orquestração (`scenario1.jcm` e `continuous.jcm`)

O arquivo `.jcm` declara os agentes, o ambiente e a organização. No modo contínuo, a infraestrutura [ORA4MAS](03-moise-organizacao.md#ora4mas-em-execução) mantém os grupos e esquemas declarados, enquanto os [planos AgentSpeak e as mensagens KQML](01-jason-agentes-bdi.md#guia-prático-de-programação-agentspeak-para-o-cenário-city) executam a estratégia dos veículos.

O arquivo `.jcm` (*JaCaMo Project File*) é o ponto de costura declarativo que reúne agentes Jason, artefatos CArtAgO e organizações Moise em uma única aplicação executada por `jacamo.infra.JaCaMoLauncher`. O repositório disponibiliza duas configurações prontas:

* **[scenario1.jcm](../../scenario1.jcm) (raiz — Modo Clássico de 2016):** instancia `vehicle1` a `vehicle16` sobre `vehicle.asl` com a organização original `organization.xml` (`./gradlew timeA`).
* **[conf/team-g1/continuous.jcm](../../conf/team-g1/continuous.jcm) (Modo Contínuo de 2026):** instancia os 16 veículos sobre `continuous/continuous_vehicle.asl` divididos nos quatro grupos independentes de `organization-continuous.xml` (`./gradlew timeA -Pcontinuous`).

Cada bloco de um arquivo `.jcm` cumpre três responsabilidades diretas:
1. **Criação dos 16 agentes e vínculo com as conexões EIS:** passa a meta inicial `register_EIS("connectionA1")` .. `register_EIS("connectionA16")` para que cada veículo crie seu artefato e faça login como `a1`..`a16` no servidor MASSim.
2. **Instanciação dos grupos e esquemas Moise:** escala cada agente em seu papel (`car`, `drone`, `motorcycle`, `truck`) na mesma ordem definida para as entidades do Time A no XML de simulação do servidor, vinculando cada grupo ao seu esquema (`responsible-for`).
3. **Resolução de caminhos e bibliotecas (`asl-path` e templates `$jacamoJar`):** aponta para os diretórios de código AgentSpeak e conecta os templates internos de `lib/jacamo.jar` (`common-cartago.asl`, `common-moise.asl` e `org-obedient.asl`).

---

## Topologia Completa dos Processos em Execução

Durante uma partida completa na máquina local, convivem até quatro processos independentes comunicando-se via TCP e Java RMI:

```mermaid
flowchart TD
    SRV["1. Servidor MASSim 2016-1.3.2 (Porta TCP 12300 / Registro RMI 1099)"]
    TA["2. Time A — JaCaMo (16 veículos cooperativos: a1..a16)"]
    TB["3. Time B — Java Puro (16 agentes SimpleAgent oponentes: b1..b16)"]
    MON["4. Visualização Ao Vivo: GraphMonitor Desktop (RMI 1099) ou Monitor Web (HTTP 8765)"]

    TA <-->|"Percepções e Ações em XML sobre TCP (12300)"| SRV
    TB <-->|"Autenticação e skip em XML sobre TCP (12300)"| SRV
    SRV -.->|"Estado do mundo publicado via RMI (1099) / XMLs"| MON
```

---

## Ritual de Inicialização da Competição e Sincronismo de Largada

Uma dúvida recorrente de quem executa o simulador manualmente é saber **se subir o Time A antes do Time B concede alguma vantagem indevida ao primeiro que conectar**. A resposta arquitetural do servidor MASSim é **não**:

```mermaid
flowchart TD
    S1["Passo 1 — Subir o Servidor (./gradlew server -Pcontinuous)"]
    S2["Passo 2 — Subir Time A (./gradlew timeA -Pcontinuous) e Time B (./gradlew timeB)"]
    S3["Barreira de Autenticação: os 32 agentes conectam e ficam parados aguardando simStart"]
    S4["Passo 3 — Pressionar Enter no console do Servidor: partida inicia no Passo 0 para ambos no mesmo instante"]
    S5["Passo 4 — Abrir o Monitor Desktop (./gradlew monitor) já com o mundo criado"]
    S6["Passo 5 — Ao encerrar execuções manuais, limpar resíduos com ./tools/clean.sh"]

    S1 --> S2
    S2 --> S3
    S3 --> S4
    S4 --> S5
    S5 --> S6
```

1. **Sincronismo rigoroso de largada:** enquanto o operador não aguarda as `32/32` conexões e não pressiona `Enter` no console do servidor, **nenhum passo de simulação existe**. O servidor dispara o pacote `simStart` e o `step(0)` simultaneamente para todos os 32 veículos, concedendo a mesma janela de tempo em cada turno para ambos os times.
2. **Por que abrir o `./gradlew monitor` somente após o `Enter`:** antes de o servidor iniciar a primeira simulação (`sim1of3`), o objeto `world` ainda é nulo no serviço RMI; se o monitor desktop de 2016 for aberto antes da largada e receber um clique na interface, o renderizador interno lança `NullPointerException`. Abrindo-o após o `Enter` (ou usando `./tools/smoke-test.sh --continuous --monitor` / `--web`), a visualização já encontra a cidade carregada.
3. **Por que os veículos azuis (Time B) permanecem parados no mapa:** a configuração padrão de `./gradlew timeB` instancia `massim.javaagents.agents.SimpleAgent`, um agente de referência propositalmente passivo que apenas cumpre o protocolo de autenticação e responde `skip` a cada turno para permitir que o servidor valide os 32 slots da partida. Para assistir a uma disputa competitiva real entre duas equipes ativas, é necessário substituir ou estender o Time B com outra implementação estratégica.
4. **Cuidado com a limpeza em execuções não integradas:** sempre que os processos forem iniciados separadamente (manualmente ou por um agente de inteligência artificial), a execução gera dezenas de megabytes em `log/`, `xmls/`, `graphs/` e `*.raw`. A finalização deve sempre incluir `./tools/clean.sh` (ou recorrer a `./tools/smoke-test.sh`, que automatiza subida e limpeza completa).

---

## Ferramentas de Inspeção e Monitoramento

Além dos dois monitores geográficos da cidade (`./gradlew monitor` em Swing e `./tools/smoke-test.sh --web` no navegador em `http://127.0.0.1:8765`), o JaCaMo oferece três janelas nativas de depuração interna da equipe:

* **MASConsole:** console central com abas individuais para `vehicle1`..`vehicle16`, exibindo todas as mensagens `.print(...)` e eventuais falhas de plano.
* **Mind Inspector (Inspetor de Mente BDI):** acessível pelo botão no *MASConsole*, mostra em tempo real todas as **Crenças** atuais de qualquer veículo (inclusive sua fonte `[source(percept)]`, `[source(self)]` ou `[source(vehicle1)]`) e a pilha exata de **Intenções** em andamento.
* **Organizational Inspector (Inspetor Moise):** ativado pela diretiva `debug` dentro dos blocos `group` e `scheme` do arquivo `.jcm`, exibe visualmente quais agentes adotaram cada papel, quais metas organizacionais já foram cumpridas e quais obrigações normativas estão ativas no momento.

---

## Referências

AHLBRECHT, Tobias; DIX, Jürgen; FIEKAS, Niklas. Multi-Agent Programming Contest 2016. **International Journal of Agent-Oriented Software Engineering**, Olney, v. 6, n. 1, p. 58-85, 2018. Pré-impressão arquivada em: `docs/papers/mapc2016.pdf`.

BOISSIER, Olivier; BORDINI, Rafael H.; HÜBNER, Jomi F.; RICCI, Alessandro. **Multi-agent oriented programming: programming multi-agent systems using JaCaMo**. Cambridge: MIT Press, 2020.

BOISSIER, Olivier; BORDINI, Rafael H.; HÜBNER, Jomi F.; RICCI, Alessandro; SANTI, Andrea. Multi-agent oriented programming with JaCaMo. **Science of Computer Programming**, Amsterdam, v. 78, n. 6, p. 747-761, jun. 2013.

CLAUSTHAL UNIVERSITY OF TECHNOLOGY. **MASSim Server Documentation**. Clausthal-Zellerfeld: TU Clausthal, 2016. Manual oficial arquivado em: `docs/contest-2016/documents/massim-server.pdf`.
