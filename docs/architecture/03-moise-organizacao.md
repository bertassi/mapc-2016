# Capítulo 3 — Moise: Governança Organizacional, Papéis, Missões e Normas

## Para Que Serve o Moise: Dimensões Estrutural, Funcional e Normativa

Em uma frota heterogênea de 16 veículos — onde um Drone voa rápido (`speed=5`) mas carrega apenas `100` de volume, enquanto um Caminhão é lento (`speed=2`) mas transporta `3000` de carga — deixar cada agente agir por conta própria leva rapidamente ao caos: vários agentes compram a mesma ferramenta cara ou comparecem a oficinas diferentes.

O modelo **MOISE+** (HÜBNER; SICHMAN; BOISSIER, 2007) resolve esse problema externalizando a governança da equipe em um arquivo declarativo XML dividido em **três especificações ortogonais**:

```mermaid
flowchart TD
    MOISE["Modelo Organizacional MOISE+"]
    EST["1. Especificação Estrutural (Quem compõe a organização?)"]
    FUN["2. Especificação Funcional (Quais metas coletivas e missões existem?)"]
    NOR["3. Especificação Normativa (Qual papel responde por qual missão?)"]

    MOISE --> EST
    MOISE --> FUN
    MOISE --> NOR

    EST --> E1["Papéis (role), relações de herança e grupos (group-specification com min/max)"]
    FUN --> F1["Esquemas sociais (scheme) decompondo metas globais em planos sequenciais ou paralelos e missões (mission)"]
    NOR --> N1["Normas explícitas (norm) de obrigação (obligation) ou permissão (permission) ligando role a mission"]
```

---

## ORA4MAS em execução

**ORA4MAS** (*Organizational Artifacts for Multi-Agent Systems*) é a infraestrutura que mantém o estado da organização durante a execução. O XML do **Moise** especifica a composição dos grupos, as metas e as normas. O **CArtAgO** fornece operações e propriedades observáveis para que os agentes consultem e atualizem o estado da organização. O **Jason** trata os eventos resultantes em planos AgentSpeak. [Arquitetura ORA4MAS](https://cris.unibo.it/handle/11585/58733) · [Documentação dos artefatos](https://www.emse.fr/~boissier/enseignement/maop14/DOC/moise/ora4mas/ora4mas-basic.html)

* **`GroupBoard`:** gerencia quem adotou cada papel (`adoptRole`), verifica se o grupo já atingiu a formação mínima válida (*well-formed*) e vincula o grupo aos esquemas sociais pelos quais é responsável.
* **`SchemeBoard`:** acompanha em tempo real quais metas da árvore funcional já estão habilitadas, emite obrigações normativas aos agentes comprometidos com cada missão e recebe a confirmação `goalAchieved(...)` quando uma meta termina.
* **Obediência automática no Jason (`org-obedient.asl`):** ao incluir os templates `$jacamoJar/templates/common-moise.asl` e `$jacamoJar/templates/org-obedient.asl`, cada veículo Jason passa a observar o `GroupBoard` e o `SchemeBoard`, comprometendo-se automaticamente com suas missões e disparando os planos `+!meta` assim que suas obrigações ficam ativas.

### Exemplo na oficina

Imagine dois quadros: um mostra **quem está escalado**, o outro mostra **o trabalho atribuído**. No modo contínuo, o [arquivo `continuous.jcm`](../../conf/team-g1/continuous.jcm) escala `vehicle2` como `drone` em `squad1` e vincula o grupo ao esquema `play1`. O `GroupBoard` registra essa composição. O [XML do Moise](../../src/org/organization-continuous.xml) liga `drone` à missão `m_drone`, que inclui a meta `runSquadDrone`. O `SchemeBoard` publica a obrigação e o template `org-obedient.asl` trata o compromisso com a missão e o disparo da meta. Durante o plano do drone, as ordens de cada encomenda, como buscar `material1`, chegam por [mensagens Jason](01-jason-agentes-bdi.md#kqml-e-mensagens-entre-agentes).

```mermaid
flowchart LR
    G["GroupBoard: vehicle2 ocupa drone no squad1"] --> S["SchemeBoard: missão m_drone no play1"]
    S --> O["Jason: obrigação gera a meta runSquadDrone"]
    O --> P["Plano contínuo: drone recebe tarefas por mensagem"]
```

O *Organizational Inspector* permite inspecionar a composição e as missões. O *Mind Inspector* mostra a execução das metas no agente. A configuração de ambos está no [capítulo de integração](04-integracao-jacamo-no-projeto.md#ferramentas-de-inspeção-e-monitoramento).

---

## O Moise neste Projeto: Da Equipe Única (2016) aos 4 Esquadrões (2026)

O repositório conserva em [src/org/](../../src/org/) as duas especificações organizacionais que marcam a evolução do projeto:

```mermaid
flowchart TD
    subgraph ORG16["Organização de 2016 (src/org/organization.xml)"]
        G16["1 Grupo Único ('team' com 16 agentes: 4 car, 4 drone, 4 motorcycle, 4 truck)"]
        S16["1 Esquema Único ('mapc_sch'): metas paralelas !runCar, !runDrone, !runMotorcycle, !runTruck"]
        G16 --> S16
    end

    subgraph ORG26["Organização Contínua de 2026 (src/org/organization-continuous.xml)"]
        G26A["Grupo squad1 (vehicle1..4) -> Esquema contínuo independente"]
        G26B["Grupo squad2 (vehicle5..8) -> Esquema contínuo independente"]
        G26C["Grupo squad3 (vehicle9..12) -> Esquema contínuo independente"]
        G26D["Grupo squad4 (vehicle13..16) -> Esquema contínuo independente"]
    end

    ORG16 -->|"Redesenho para paralelismo real da frota"| ORG26
```

1. **Modelo de 2016 ([src/org/organization.xml](../../src/org/organization.xml) + [scenario1.jcm](../../scenario1.jcm)):** reunia os 16 veículos em um único grupo `jacamo_team` vinculado a um único esquema `mapcplay`, disparando simultaneamente `!runCar`, `!runDrone`, `!runMotorcycle` e `!runTruck` (diagramados originalmente no Microsoft Visio para a apresentação de 17/06/2016 na Poli-USP).
2. **Modelo Contínuo de 2026 ([src/org/organization-continuous.xml](../../src/org/organization-continuous.xml) + [conf/team-g1/continuous.jcm](../../conf/team-g1/continuous.jcm)):** particiona os 16 agentes em **quatro células operacionais simétricas** (`squad1` a `squad4`), cada uma com exatamente 1 Carro líder (papel `car`, obrigado à missão `m_leader`), 1 Drone, 1 Motocicleta e 1 Caminhão. Dessa forma, os quatro esquadrões operam em paralelo pelas ruas da cidade sem gargalo centralizado, coordenando internamente a montagem de itens complexos como o `material3`:

```mermaid
sequenceDiagram
    participant C as Carro Líder (tool2)
    participant D as Drone (tool1 + 2x material1)
    participant M as Motocicleta (tool3 + 2x base2)
    participant T as Caminhão (1x base3)
    participant W as Oficina (workshop1)

    par Aquisição Paralela de Insumos e Ferramentas do Esquadrão
        C->>W: Garante tool2 e desloca-se para workshop1
    and
        D->>W: Garante tool1, produz 2x material1 e desloca-se para workshop1
    and
        M->>W: Garante tool3, compra 2x base2 e desloca-se para workshop1
    and
        T->>W: Compra 1x base3 e desloca-se para workshop1
    end

    C->>C: Confirma barreira de chegada dos 4 veículos e define StepTarget = CurS + 4
    C-->>D: .send(go_assist(..., StepTarget))
    C-->>M: .send(go_assist(..., StepTarget))
    C-->>T: .send(go_assist(..., StepTarget))

    par Execução Sincronizada Exata no Passo StepTarget
        C->>W: assemble(material3) -> successful!
    and
        D->>W: assist_assemble(CarroLider) -> successful!
    and
        M->>W: assist_assemble(CarroLider) -> successful!
    and
        T->>W: assist_assemble(CarroLider) -> successful!
    end
```

---

## Guia Prático: Evoluindo Papéis, Esquemas e Obrigações

Para criar um novo papel especializado (por exemplo, um explorador dedicado a leilões) ou alterar a decomposição de metas:

1. **Edição da especificação XML em `src/org/`** (pasta onde o `JaCaMoLauncher` localiza automaticamente os recursos organizacionais):
   * deve-se adicionar o `<role id="novo_papel" />` e definir sua cardinalidade `<role id="novo_papel" min="1" max="2"/>` na `<group-specification>`;
   * deve-se incluir a nova `<goal id="executarMissaoNova"/>` dentro do `<scheme>` (usando `operator="sequence"` para etapas dependentes ou `operator="parallel"` para atuação concorrente) e agrupá-la em uma `<mission id="missao_nova">`;
   * ambos devem ser conectados na `<normative-specification>` com `<norm id="n_nova" type="obligation" role="novo_papel" mission="missao_nova"/>`.
2. **Implementação do plano correspondente `+!executarMissaoNova` no arquivo `.asl`** dos agentes escalados para aquele papel no arquivo `.jcm`.

---

## Referências

BOISSIER, Olivier; BORDINI, Rafael H.; HÜBNER, Jomi F.; RICCI, Alessandro; SANTI, Andrea. Multi-agent oriented programming with JaCaMo. **Science of Computer Programming**, Amsterdam, v. 78, n. 6, p. 747-761, jun. 2013.

HÜBNER, Jomi F.; BOISSIER, Olivier; KITIO, Rosine; RICCI, Alessandro. Instrumenting multi-agent organisations with organisational artifacts and agents. **Autonomous Agents and Multi-Agent Systems**, Dordrecht, v. 20, n. 3, p. 369-400, maio 2010.

HÜBNER, Jomi F.; SICHMAN, Jaime Simão; BOISSIER, Olivier. Developing organised multiagent systems using the MOISE+ model: programming issues at the system and agent levels. **International Journal of Agent-Oriented Software Engineering**, Olney, v. 1, n. 3/4, p. 370-395, 2007.
