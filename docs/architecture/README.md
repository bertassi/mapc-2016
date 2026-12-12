# Arquitetura Multiagentes com o Framework JaCaMo

Esta pasta documenta os três componentes do framework **JaCaMo** (**Ja**son + **Ca**rtAgO + **Mo**ise), a integração entre os componentes e a implementação no repositório.

---

## Os Três Pilares: Agentes (Jason), Ambiente (CArtAgO) e Organização (Moise)

Em problemas reais de Sistemas Multiagentes — como coordenar 16 veículos autônomos diferentes em uma cidade dinâmica — misturar lógica cognitiva, sockets de rede e regras de divisão de trabalho dentro de uma única classe gera código impossível de manter. O **JaCaMo** (BOISSIER et al., 2013; BOISSIER et al., 2020) separa o sistema em **três níveis de abstração de primeira classe**:

1. **Jason (dimensão dos agentes):** linguagem **AgentSpeak** baseada no modelo **BDI (*Beliefs, Desires, Intentions*)**, usada para definir crenças, metas e planos de cada veículo.
2. **CArtAgO + EIS (Dimensão de Ambiente — *Onde os agentes vivem e como tocam o mundo externo?*):** infraestrutura baseada na metáfora **Agentes & Artefatos**. Serve para encapsular recursos compartilhados, protocolos de rede e sensores como **artefatos** dotados de operações acionáveis (`@OPERATION`) e propriedades observáveis (*Observable Properties*).
3. **Moise (Dimensão Organizacional — *Como o grupo divide papéis, metas e deveres?*):** modelo **MOISE+** dividido nas especificações estrutural, funcional e normativa. Serve para declarar externamente papéis, esquemas de metas coletivas e normas de obrigação ou permissão, sem engessar a mente interna dos agentes.

---

## Como os Três Pilares se Integram para Resolver Problemas

O CArtAgO integra o ambiente e a organização ao JaCaMo. A [infraestrutura **ORA4MAS**](03-moise-organizacao.md#ora4mas-em-execução) mantém a organização **Moise** em execução por meio dos artefatos `GroupBoard` e `SchemeBoard`. No **Jason**, crenças observáveis e operações dão acesso ao ambiente simulado e às regras da equipe.

```mermaid
flowchart TD
    MOISE["1. Dimensão Organizacional — Moise (organization.xml / organization-continuous.xml)"]
    ORA["Artefatos Organizacionais ORA4MAS (GroupBoard e SchemeBoard)"]
    JASON["2. Dimensão de Agentes — Jason (16 mentes BDI em AgentSpeak .asl)"]
    CART["3. Dimensão de Ambiente — CArtAgO (16 artefatos EISArtifact + Translator)"]
    SIM["Simulador Urbano Externo — Servidor MASSim 2016 (TCP 12300)"]

    MOISE -->|"Instancia grupos, papéis, missões e normas"| ORA
    ORA -->|"Propriedades observáveis geram obrigações (+obligation) na mente"| JASON
    JASON -->|"Cumpre metas e sinaliza progresso organizacional (goalAchieved)"| ORA
    JASON -->|"Invoca operações de ambiente (@OPERATION action)"| CART
    CART -->|"Converte percepções em crenças automáticas (+step, +charge, +shop)"| JASON
    CART <-->|"Pacotes XML sobre TCP via eismassim-2.8"| SIM
```

A seguir, um problema concreto da competição — **fabricar e entregar um `material3`** — é resolvido pela cooperação das três dimensões:
* o **Moise** define que um esquadrão possui um Carro líder, um Drone, uma Motocicleta e um Caminhão, atribuindo a cada papel sua missão normativa;
* o **CArtAgO (`EISArtifact`)** lê continuamente o estado da cidade no servidor MASSim e injeta nas mentes dos veículos as crenças atualizadas de passo (`step`), bateria (`charge`), lojas (`shop`), receitas (`product`) e trabalhos (`pricedJob`);
* o **Jason** delibera sobre essas crenças, coordena por mensagens (`.send` / `.broadcast`) quem compra cada insumo, sincroniza a chegada na oficina e dispara no mesmo turno as operações `assemble` e `assist_assemble` de volta ao **CArtAgO**, que transmite o XML ao servidor.

---

## Sumário dos Capítulos de Arquitetura

1. **[Capítulo 1 — Jason: Raciocínio Cognitivo BDI e Linguagem AgentSpeak](01-jason-agentes-bdi.md)**
   Ciclo BDI, [AgentSpeak e regras de estilo Prolog](01-jason-agentes-bdi.md#agentspeak-e-regras-de-estilo-prolog) para consultar crenças e escolher planos, [KQML e mensagens](01-jason-agentes-bdi.md#kqml-e-mensagens-entre-agentes) para coordenar os veículos, e controle de ações por passo.
2. **[Capítulo 2 — CArtAgO e EIS: Artefatos de Ambiente e Percepção](02-cartago-e-eis-ambiente.md)**
   Metáfora Agentes & Artefatos, padrão *Environment Interface Standard* (EIS), funcionamento interno de `EISArtifact.java` e `Translator.java`, esvaziamento integral da fila de percepções e como criar novas operações e propriedades observáveis.
3. **[Capítulo 3 — Moise: Governança Organizacional, Papéis, Missões e Normas](03-moise-organizacao.md)**
   Papéis, missões e normas do MOISE+, [exemplo de ORA4MAS na oficina](03-moise-organizacao.md#exemplo-na-oficina) e comparação entre a organização única de 2016 e os quatro esquadrões de 2026.
4. **[Capítulo 4 — JaCaMo Integrado: Topologia, Execução e Depuração](04-integracao-jacamo-no-projeto.md)**
   Anatomia dos arquivos de projeto (`scenario1.jcm` e `continuous.jcm`), topologia completa dos processos locais, ritual sincronizado de largada da competição, comportamento do Time B e uso das ferramentas visuais de inspeção (*Mind Inspector*, *Organizational Inspector*, `GraphMonitor` e Monitor Web).

A trajetória histórica do projeto na USP em 2016 e seu resgate dez anos depois está detalhada em [../origin-story/README.md](../origin-story/README.md).

---

## Referências

BEHRENS, Tristan M.; DASTANI, Mehdi; DIX, Jürgen; HÜBNER, Jomi F.; NOVÁK, Peter. An interface for agent-environment interaction. In: INTERNATIONAL WORKSHOP ON PROGRAMMING MULTI-AGENT SYSTEMS (ProMAS), 8., 2010, Toronto. **Revised Selected Papers** [...]. Berlin: Springer, 2011. p. 139-158.

BOISSIER, Olivier; BORDINI, Rafael H.; HÜBNER, Jomi F.; RICCI, Alessandro. **Multi-agent oriented programming: programming multi-agent systems using JaCaMo**. Cambridge: MIT Press, 2020.

BOISSIER, Olivier; BORDINI, Rafael H.; HÜBNER, Jomi F.; RICCI, Alessandro; SANTI, Andrea. Multi-agent oriented programming with JaCaMo. **Science of Computer Programming**, Amsterdam, v. 78, n. 6, p. 747-761, jun. 2013.

BORDINI, Rafael H.; HÜBNER, Jomi F.; WOOLDRIDGE, Michael. **Programming multi-agent systems in AgentSpeak using Jason**. Chichester: John Wiley & Sons, 2007.

HÜBNER, Jomi F.; SICHMAN, Jaime Simão; BOISSIER, Olivier. Developing organised multiagent systems using the MOISE+ model: programming issues at the system and agent levels. **International Journal of Agent-Oriented Software Engineering**, Olney, v. 1, n. 3/4, p. 370-395, 2007.

RICCI, Alessandro; PIUNTI, Michele; VIROLI, Mirko. Environment programming in multi-agent systems: an artifact-based perspective. **Autonomous Agents and Multi-Agent Systems**, Dordrecht, v. 23, n. 2, p. 158-192, set. 2011.
