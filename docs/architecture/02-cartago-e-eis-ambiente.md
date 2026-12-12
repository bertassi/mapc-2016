# Capítulo 2 — CArtAgO e EIS: Artefatos de Ambiente e Percepção

## Para Que Servem o CArtAgO (Agentes & Artefatos) e o Padrão EIS

Os agentes BDI escritos em Jason tratam símbolos lógicos, metas e intenções. Sockets TCP, serialização XML e controle de threads de rede ficam na camada de ambiente, que combina dois padrões complementares:

1. **CArtAgO (*Common Artifact Infrastructure for Agents Open Environments*):** implementa o meta-modelo **Agentes & Artefatos (A&A)** (RICCI; PIUNTI; VIROLI, 2011). Nele, o ambiente onde os agentes trabalham é composto por **artefatos** — entidades de primeira classe sem autonomia própria, projetadas para oferecer funcionalidades e percepções aos agentes por meio de duas interfaces:
   * **Operações (`@OPERATION`):** ações que um agente pode invocar sobre o artefato (equivalentes aos controles de um equipamento);
   * **Propriedades Observáveis (*Observable Properties*) e Sinais:** variáveis de estado mantidas pelo artefato que, quando observadas por um agente (`focus`), são espelhadas automaticamente como crenças na mente BDI.
2. **EIS (*Environment Interface Standard*) e `eismassim`:** o **EIS** (`lib/eis-0.3.jar`) padroniza em Java a comunicação entre plataformas multiagentes e simuladores externos por meio da representação intermediária *IILang* (`Percept`, `Action`, `Function`, `Numeral`, `Identifier`) (BEHRENS et al., 2011). Já o **`eismassim`** (`lib/eismassim-2.8.jar`), fornecido pela TU Clausthal, implementa o EIS especificamente para o servidor MASSim: lê `eismassimconfig.xml`, mantém as conexões TCP na porta `12300` e traduz os pacotes XML da competição em objetos `Percept` e `Action`.

---

## Como o CArtAgO Conecta a Mente BDI ao Servidor MASSim

A ponte entre os 16 agentes Jason e o servidor MASSim reside no pacote [src/usp/mapc/g1/env/](../../src/usp/mapc/g1/env/), formado por **[EISArtifact.java](../../src/usp/mapc/g1/env/EISArtifact.java)** e **[Translator.java](../../src/usp/mapc/g1/env/Translator.java)**:

```mermaid
sequenceDiagram
    participant Ag as Agente Jason (ex: vehicle1)
    participant Art as Artefato CArtAgO (EISArtifact)
    participant Tr as Tradutor (Translator.java)
    participant EIS as Cliente eismassim-2.8
    participant Srv as Servidor MASSim (TCP 12300)

    Note over Ag,Srv: 1. Inicialização Individual (+!register_EIS)
    Ag->>Art: makeArtifact("perso_art_vehicle1", "EISArtifact") + focus
    Ag->>Art: registerEISEntity("connectionA1")
    Art->>EIS: registerAgent + associateEntity("connectionA1")
    EIS->>Srv: Autenticação XML (username="a1")
    Srv-->>EIS: Confirmação de Login

    Note over Ag,Srv: 2. Percepção Contínua com Dreno Integral de Fila
    Srv-->>EIS: Enfileira pacotes XML de percepção (simStart / request-action do Step N)
    loop Operação interna receiving() a cada 100 ms
        Art->>EIS: Drena todos os pacotes disponíveis em getAllPercepts()
        Art->>Tr: perceptToLiteral(percept)
        Tr-->>Art: Termos Jason (charge, inFacility, pricedJob, step)
        Art-->>Ag: Atualiza defineObsProperty / removeObsPropertyByTemplate (+step por último)
    end

    Note over Ag,Srv: 3. Execução de Ação no Passo N
    Ag->>Art: @OPERATION action("assemble(item(material3))")
    Art->>Tr: literalToAction(termo)
    Tr-->>Art: eis.iilang.Action("assemble", ...)
    Art->>EIS: performAction("vehicle1", action, "connectionA1")
    EIS->>Srv: Pacote XML <action type="assemble" .../>
```

---

### Exemplo na oficina

Depois de receber a ordem de preparação, o drone precisa transportar `material1`. Uma percepção `charge` enviada pelo MASSim chega ao agente pelo EIS e pelo artefato CArtAgO. O plano contínuo consulta a carga antes de deslocamentos e pode decidir recarregar. A decisão de recarga é do agente. A execução de `charge` e a atualização da bateria são do simulador. [Plano do drone](../../src/usp/mapc/g1/agt/continuous/continuous_vehicle.asl)

```mermaid
flowchart LR
    S["MASSim: informa a carga da bateria"] --> A["EISArtifact: publica charge"]
    A --> J["Jason: considera recarregar antes de seguir"]
    J --> C["EISArtifact: encaminha a ação escolhida ao MASSim"]
```

## Por Dentro de `EISArtifact.java` e `Translator.java`

### 1. Dezesseis artefatos dedicados (isolamento por veículo)
Cada veículo instancia seu próprio artefato CArtAgO (`perso_art_vehicle1` até `perso_art_vehicle16`) associado exclusivamente à sua conexão (`connectionA1` a `connectionA16` em `eismassimconfig.xml`). Esse isolamento evita contenção de *locks* internos do CArtAgO quando os 16 veículos processam percepções e enviam ações simultaneamente.

### 2. Dreno completo da fila de percepções em `receiving()`
Como `eismassimconfig.xml` utiliza `queued="yes"` para preservar mensagens assíncronas críticas como `simStart` e `simEnd`, cada chamada a `getAllPercepts()` no `eismassim-2.8` retira apenas um elemento da fila (`poll()`). Para impedir que atrasos momentâneos acumulem passos velhos na fila, a operação interna `receiving()` executa um laço `while (true)` que esvazia todos os pacotes pendentes naquela janela de `100 ms`, garantindo que todos os veículos do esquadrão operem sempre sincronizados no passo corrente do servidor.

### 3. Separação entre percepções estáticas de partida e percepções dinâmicas de passo
No final de `EISArtifact.java`, dois conjuntos controlam o ciclo de vida das propriedades observáveis:
* **`match_obs_prop`** (`steps`, `product`, `role`): atributos recebidos uma única vez no `simStart` e mantidos fixos até o fim da simulação;
* **`step_obs_prop`** (`step`, `charge`, `load`, `lat`, `lon`, `routeLength`, `inFacility`, `item`, `shop`, `workshop`, `chargingStation`, `dump`, `storage`, `auctionJob`, `pricedJob`, `jobTaken`, `lastAction`, `lastActionParam`, `lastActionResult`, `simEnd`, etc.): percepções recalculadas a cada turno por diferencial entre o passo anterior e o atual, publicando **`step(N)` sempre por último** para sinalizar ao agente Jason que todas as demais crenças daquele turno já estão consistentes.

> **Inclusão de percepções:** `match_obs_prop` e `step_obs_prop` definem as propriedades observáveis. Para expor um atributo adicional do protocolo de 2016 aos agentes Jason, como `map` ou `seedCapital` do `simStart`, acrescentar o nome da percepção ao conjunto correspondente em `EISArtifact.java`.

---

## Guia Prático: Criando Operações e Propriedades Observáveis

Para disponibilizar uma nova capacidade computacional em Java (por exemplo, um cálculo pesado de rota ou otimização de carga) diretamente aos planos `.asl`:

1. **Declaração de um método anotado com `@OPERATION` no artefato CArtAgO:**
   ```java
   @OPERATION
   void calcularRotaMaisCurta(double lat1, double lon1, double lat2, double lon2, OpFeedbackParam<Double> distancia) {
       double d = Math.hypot(lat2 - lat1, lon2 - lon1);
       distancia.set(d);
   }
   ```
2. **Invocação da operação no plano AgentSpeak do veículo (que já executou `focus` no artefato):**
   ```prolog
   +!avaliar_deslocamento(LatDestino, LonDestino) : lat(MinhaLat) & lon(MinhaLon)
   <-  calcularRotaMaisCurta(MinhaLat, MinhaLon, LatDestino, LonDestino, Dist);
       .print("Distância euclidiana calculada no artefato: ", Dist).
   ```
3. **Para expor estados contínuos ou eventos pontuais a partir do Java:**
   * `defineObsProperty("nomeCrenca", valor)` e `removeObsPropertyByTemplate("nomeCrenca", valorAntigo)` servem para estados duradouros na Base de Crenças;
   * `signal("nomeEvento", parametro)` serve para disparar um evento único `+nomeEvento(parametro)` sem gravar crença permanente.

---

## Referências

BEHRENS, Tristan M.; DASTANI, Mehdi; DIX, Jürgen; HÜBNER, Jomi F.; NOVÁK, Peter. An interface for agent-environment interaction. In: INTERNATIONAL WORKSHOP ON PROGRAMMING MULTI-AGENT SYSTEMS (ProMAS), 8., 2010, Toronto. **Revised Selected Papers** [...]. Berlin: Springer, 2011. p. 139-158.

CLAUSTHAL UNIVERSITY OF TECHNOLOGY. **EISMASSim: An EIS Wrapper for the MASSim Server**. Clausthal-Zellerfeld: TU Clausthal, 2016. Manual oficial arquivado em: `docs/contest-2016/documents/eismassim.pdf`.

RICCI, Alessandro; PIUNTI, Michele; VIROLI, Mirko. Environment programming in multi-agent systems: an artifact-based perspective. **Autonomous Agents and Multi-Agent Systems**, Dordrecht, v. 23, n. 2, p. 158-192, set. 2011.
