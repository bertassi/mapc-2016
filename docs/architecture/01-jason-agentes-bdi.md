# Capítulo 1 — Jason: Raciocínio Cognitivo BDI e Linguagem AgentSpeak

## Para Que Serve o Jason e Como Funciona o Ciclo BDI

O **Jason** (BORDINI; HÜBNER; WOOLDRIDGE, 2007) é um interpretador escrito em Java para uma versão estendida da linguagem **AgentSpeak**, projetado para implementar agentes autônomos segundo a arquitetura filosófica e computacional **BDI (*Beliefs, Desires, Intentions* — Crenças, Desejos e Intenções)** proposta originalmente por Bratman e formalizada por Rao e Georgeff.

Enquanto um programa imperativo convencional fica preso em desvios condicionais rígidos, um agente Jason executa um **ciclo contínuo de raciocínio prático** a cada instante:

* **Crenças (*Beliefs*):** fatos simbólicos em lógica de primeira ordem que representam o que o agente sabe no momento sobre o ambiente, sobre si próprio e sobre os colegas — como `step(42)`, `charge(250)`, `inFacility(shop1)`, `item(tool1, 1)` ou `pricedJob(job4, storage1, 10, 350, 8200, [...])`.
* **Desejos / Metas (*Desires / Goals*):** estados futuros que o agente busca realizar (metas de realização prefixadas por `!`, como `!buy_item(tool1, 1)`) ou consultas dedutivas à sua base de conhecimento (metas de teste prefixadas por `?`, como `?find_shop(Item, Loja)`).
* **Planos (*Plans*):** regras práticas na forma `evento_gatilho : contexto <- corpo`, que informam sob quais condições de crença um determinado procedimento é adequado para responder a uma nova meta ou mudança no mundo.
* **Intenções (*Intentions*):** pilhas ativas de planos com os quais o agente se comprometeu e que está executando passo a passo.

```mermaid
flowchart TD
    PERC["Propriedades Observáveis (CArtAgO e Moise)"]
    MSG["Mensagens KQML entre Agentes (.send / .broadcast)"]
    BB[("Base de Crenças do Agente (Belief Base)")]
    EV["Fila de Eventos (+crença, -crença, +!meta, -!meta)"]
    SEL["Seleção de Plano Aplicável (Unificação de Contexto Lógico)"]
    INT["Conjunto de Intenções em Execução"]
    ACT["Execução de Operação no Artefato ou Submeta"]

    PERC --> BB
    MSG --> BB
    BB -->|"Adição ou remoção gera evento"| EV
    EV --> SEL
    SEL -->|"Empilha plano escolhido"| INT
    INT -->|"Cria submeta (!goto, !buy)"| EV
    INT -->|"Invoca @OPERATION no CArtAgO"| ACT
```

---

## Como o Jason Conversa com o CArtAgO e o Moise

No JaCaMo, o Jason não precisa de código imperativo para consultar sensores nem para checar regras organizacionais:
1. **Integração Jason ↔ CArtAgO:** quando um agente executa `focus(ArtifactId)`, toda propriedade observável publicada pelo artefato Java aparece instantaneamente na Base de Crenças do agente (disparando eventos `+propriedade(...)`), e qualquer método `@OPERATION` do artefato pode ser chamado diretamente no corpo de um plano AgentSpeak como se fosse uma ação nativa.
2. **Integração Jason ↔ Moise:** ao incluir os templates padrão `common-moise.asl` e `org-obedient.asl`, quando o esquema organizacional Moise habilita uma missão para o papel do agente, surge na mente dele uma obrigação normativa que dispara automaticamente a meta correspondente (por exemplo, `+!runCar` no modo clássico ou `+!runSquadLeader` no modo contínuo).

---

## Organização dos Planos AgentSpeak no Projeto

Todo o código cognitivo do **Time A** está em [src/usp/mapc/g1/agt/](../../src/usp/mapc/g1/agt/), dividido em duas gerações que compartilham a mesma fundação de ambiente, mas seguem arquiteturas de planos distintas:

```mermaid
flowchart TD
    subgraph MODO2016["Modo Clássico de 2016 (scenario1.jcm)"]
        V16["vehicle.asl (Registro EIS e carga dinâmica de papel)"]
        CR["common-rules.asl (Regras dedutivas Prolog-like)"]
        CP["common-plans.asl (Compra, localização e espera)"]
        AC["actions.asl (Ações MASSim com repetição automática)"]
        OP["organization-plans.asl (!runCar, !runDrone, !runMotorcycle, !runTruck)"]
        RL["car.asl / drone.asl / motorcycle.asl / truck.asl"]

        V16 --> CR
        V16 --> CP
        V16 --> AC
        V16 --> OP
        V16 -.->|"Ao perceber +role(...)"| RL
    end

    subgraph MODO2026["Modo Contínuo de 2026 (conf/team-g1/continuous.jcm)"]
        CV["continuous/continuous_vehicle.asl (4 esquadrões em laço contínuo)"]
        CV1["Seleção distribuída de pricedJob e filtro contra lojas abusivas"]
        CV2["Recarga autônoma em chargingStation e guincho (call_breakdown_service)"]
        CV3["Fila única worker_task por ajudante e montagem sincronizada até material3"]

        CV --> CV1
        CV --> CV2
        CV --> CV3
    end
```

### Papel dos arquivos principais
* **[vehicle.asl](../../src/usp/mapc/g1/agt/vehicle.asl):** ponto de partida do modo de 2016; instancia o `EISArtifact` exclusivo do veículo, carrega dinamicamente o arquivo `.asl` do papel recebido no `simStart` e limpa crenças e intenções ao receber `+simEnd`.
* **[common-rules.asl](../../src/usp/mapc/g1/agt/common-rules.asl) e [common-plans.asl](../../src/usp/mapc/g1/agt/common-plans.asl):** regras dedutivas (como `find_shop(ItemId, ShopId)`) e planos reutilizáveis de compra (`!buy_item`) e anúncio de posição (`update_location`).
* **[actions.asl](../../src/usp/mapc/g1/agt/actions.asl):** encapsula todas as ações do protocolo City 2016 (`goto`, `buy`, `assemble`, `assist_assemble`, `deliver_job`, `charge`, `continue`, `skip`, etc.) dentro da meta `!doAction(Act)`; a ação `call_breakdown_service` só é usada no modo contínuo, em `continuous_vehicle.asl`.
* **[organization-plans.asl](../../src/usp/mapc/g1/agt/organization-plans.asl):** coreografia original de 2016 que prevê uma montagem cooperativa seguida de `!skip_forever`; no código preservado, `runCar` espera os ajudantes em `workshop2` enquanto todos vão para `workshop1`, e a montagem não chega a ocorrer.
* **[continuous/continuous_vehicle.asl](../../src/usp/mapc/g1/agt/continuous/continuous_vehicle.asl):** implementação completa de 2026 em que líderes e ajudantes dos quatro esquadrões operam continuamente durante os 1000 passos.

---

## Guia Prático de Programação AgentSpeak para o Cenário City

### AgentSpeak e regras de estilo Prolog

**AgentSpeak(L)** é uma linguagem de programação de agentes baseada no modelo BDI. **Jason** executa uma versão estendida da linguagem. A relação com **Prolog** está no uso de termos, variáveis lógicas e unificação. As regras dedutivas nos arquivos `.asl` são avaliadas pelo Jason sobre a base de crenças do agente. A execução do projeto dispensa um interpretador Prolog separado. AgentSpeak acrescenta eventos, seleção de planos e execução de intenções ao raciocínio lógico. [Manual do Jason](https://jason-lang.github.io/jason/Jason.pdf)

| Construção | Para que serve | Exemplo |
|---|---|---|
| Crença | Representar um fato conhecido pelo agente | `item(base1, 5)` |
| Regra (`:-`) | Deduzir uma resposta a partir de outras crenças ou regras | `find_shop(ItemId, ShopId)` encontra correspondências no catálogo |
| Consulta (`?`) | Testar uma condição e obter valores para as variáveis | `?find_shop(base1, Loja)` |
| Plano (`gatilho : contexto <- corpo`) | Selecionar uma sequência de ações ou submetas em resposta a um evento | `+!buy_item(Item, Amount)` trata a adoção da meta de compra |

Átomos como `base1` e `shop1` representam valores concretos. Variáveis como `ItemId` e `Loja` podem receber valores por **unificação**, a comparação estrutural entre termos. `_` ignora um valor. `&` combina condições e `not` testa se uma condição não pode ser demonstrada com as crenças disponíveis. No modo original, a regra abaixo está em [common-rules.asl](../../src/usp/mapc/g1/agt/common-rules.asl). `.member` procura o item na lista associada à loja:

```text
find_shop(ItemId, ShopId) :-
    shop(ShopId, _, _, Items) &
    .member(item(ItemId, Price, Amount, _), Items).
```

Imagine uma oficina com uma encomenda de `material3`. O drone precisa de `base1` para preparar `material1`. No exemplo, a base de crenças indica `base1` no catálogo de `shop1`. A consulta `?find_shop(base1, Loja)` pode unificar `Loja` com `shop1`. A regra original verifica a presença no catálogo. A quantidade disponível e a escolha da melhor loja exigem verificações adicionais. No modo contínuo, `candidate_shop` e `best_shop` aplicam critérios de disponibilidade, preço sinalizado e distância no caminho principal. [Regras do modo contínuo](../../src/usp/mapc/g1/agt/continuous/continuous_vehicle.asl)

```mermaid
flowchart LR
    C["Crença: catálogo de shop1 contém base1"] --> Q["Consulta: find_shop(base1, Loja)"]
    Q --> U["Unificação: Loja = shop1"]
    U --> P["Plano: deslocar o veículo e tentar a compra"]
```

O trecho a seguir ilustra a diferença entre consultar uma regra (`?find_shop`) e delegar ações a submetas (`!goto`, `!buy`). A consulta fornece o nome da loja. O plano decide o que fazer com esse valor.

```text
// Caso base: meta já satisfeita quando o estoque na mochila atinge a quantidade desejada
+!buy_item(Item, Amount) : item(Item, Atual) & Atual >= Amount.

// Passo indutivo: localizar a loja, deslocar o veículo, executar a compra e revalidar o estoque
+!buy_item(Item, Amount) : step(_)
<-  ?find_shop(Item, Loja);
    !goto(Loja, 0);
    !buy(Item, Amount);
    !buy_item(Item, Amount).
```

### KQML e mensagens entre agentes

**KQML** (*Knowledge Query and Manipulation Language*) é uma linguagem de comunicação entre agentes. O Jason usa atos de comunicação nesse estilo. O **performativo** indica como o destinatário deve interpretar o conteúdo. `.send(Destinatario, Performativo, Conteudo)` envia uma mensagem a um agente e `.broadcast(Performativo, Conteudo)` difunde a mensagem aos demais. `tell` comunica uma crença, que é anotada com a origem `[source(...)]`. `achieve` solicita a adoção de uma meta. O plano do destinatário define como a meta será executada. [Performatives do Jason](https://jason-lang.github.io/jason/tech/performatives.html)

Na oficina, o carro líder envia ao drone `achieve, prep_m3_drone(Tag, Ws)`. O plano receptor registra `worker_task(...)` para a intenção que controla as ações do turno. Depois de preparar `material1` e chegar à oficina, o drone responde com `tell, m3_at_ws(Tag, drone)`. O líder espera as três confirmações e informa o passo de montagem por `tell, go_assist(...)`. Essas mensagens circulam entre agentes Jason. Os comandos de montagem seguem pelo CArtAgO e EIS até o servidor MASSim. [Planos de coordenação do `material3`](../../src/usp/mapc/g1/agt/continuous/continuous_vehicle.asl)

```mermaid
sequenceDiagram
    participant L as Carro líder
    participant D as Drone
    L->>D: achieve · preparar material1 e ir à oficina
    Note over D: Registra a tarefa e executa no laço de trabalho
    D->>L: tell · chegada à oficina confirmada
    Note over L: Aguarda também a moto e o caminhão
    L->>D: tell · passo escolhido para assistir à montagem
```

### Tolerância à falha aleatória de 1% (`failed_random`)
No regulamento do MAPC 2016, **qualquer ação enviada ao servidor possui 1% de probabilidade intrínseca de falhar aleatoriamente** com `lastActionResult(failed_random)`. Por isso, deve-se evitar invocar `action(...)` diretamente e utilizar encapsuladores que aguardam a virada de `+step(Y)`: `!doAction(Act)` (em `actions.asl`) repete automaticamente a ação enquanto o resultado não for `successful` ou `successful_partial`; `!onceAction(Act)` (em `continuous_vehicle.asl`) envia a ação uma única vez e deixa a nova tentativa ao plano chamador, que confere `lastActionResult` (como em `check_deliver_result`).

### Concorrência: uma única intenção enviando ação por passo
Como demonstrado na resolução da montagem contínua do `material3` (detalhada em [../origin-story/04-operacao-continua-e-sincronia-2026.md](../origin-story/04-operacao-continua-e-sincronia-2026.md)), não se deve permitir que duas intenções paralelas do mesmo agente chamem `action(...)` no mesmo passo `S`:
* quando um agente aguarda ordens em um laço que envia `skip` a cada turno, pedidos recebidos via `.send(..., achieve, ...)` devem apenas registrar uma crença de tarefa (`+worker_task(...)`) para que a **própria intenção principal** assuma a execução no passo seguinte;
* ao remover crenças recebidas de outro agente por `.send` ou `.broadcast`, deve-se utilizar sempre o padrão com anotação curinga `-minha_crenca(...)[source(_)]`, pois em Jason `-minha_crenca(...)` sem anotação remove apenas `source(self)`.

---

## Referências

BOISSIER, Olivier; BORDINI, Rafael H.; HÜBNER, Jomi F.; RICCI, Alessandro; SANTI, Andrea. Multi-agent oriented programming with JaCaMo. **Science of Computer Programming**, Amsterdam, v. 78, n. 6, p. 747-761, jun. 2013.

BORDINI, Rafael H.; HÜBNER, Jomi F.; WOOLDRIDGE, Michael. **Programming multi-agent systems in AgentSpeak using Jason**. Chichester: John Wiley & Sons, 2007.

RAO, Anand S. AgentSpeak(L): BDI agents speak out in a logical computable language. In: EUROPEAN WORKSHOP ON MODELLING AUTONOMOUS AGENTS IN A MULTI-AGENT WORLD (MAAMAW), 7., 1996, Eindhoven. **Proceedings** [...]. Berlin: Springer, 1996. p. 42-55.
