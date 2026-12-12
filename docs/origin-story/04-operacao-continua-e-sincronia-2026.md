# Capítulo 4 — Da Prova de Conceito aos 4 Esquadrões Contínuos (Por Que Funciona Melhor em 2026)

## Por Que a Equipe de 2016 Parava Após o Primeiro Ciclo?

Em junho de 2016, fazer toda a pilha **Jason + CArtAgO + Moise + EIS + Servidor MASSim** conversar sem cair já consumiu a maior parte do tempo disponível na disciplina PCS-5703. Por isso, a versão original entregue pelo Grupo 1 (`scenario1.jcm` e `src/usp/mapc/g1/agt/organization-plans.asl`) foi desenhada como uma **demonstração linear de ciclo único**, que esbarrava em quatro limitações estruturais:

```mermaid
flowchart TD
    LIM["Quatro Limitações da Prova de Conceito de 2016"]
    L1["1. Encerramento em !skip_forever: os planos não voltavam a procurar novos trabalhos após o 1º ciclo"]
    L2["2. Receita estática no código: insumos, ferramentas e workshop1 estavam fixos em vez de lidos de product/3"]
    L3["3. Ajudantes fixos e espera no lugar errado: todos os carros dependiam de vehicle2 a vehicle4 e os aguardavam em workshop2"]
    L4["4. Recarga desativada: desvios para postos elétricos quebravam a contagem fixa de passos da montagem"]

    LIM --> L1
    LIM --> L2
    LIM --> L3
    LIM --> L4
```

1. **Parada definitiva em `!skip_forever`:** pelo desenho dos planos, concluída a primeira sequência de compras, montagem e tentativa de entrega, cada papel (`!runCar`, `!runDrone`, `!runMotorcycle`, `!runTruck`) entrava em um laço enviando apenas `skip` até o fim da simulação. A configuração fixa do modo original tem 500 passos.
2. **Receita fixa nos planos:** os identificadores `material3`, `material1`, `base1..3`, `tool1..3` e `workshop1` estavam escritos literalmente nos arquivos `.asl`, sem consulta ao catálogo de receitas `product(...)` nem às ofertas `pricedJob(...)` enviadas pelo servidor.
3. **Ajudantes fixos e espera no lugar errado:** embora os 16 agentes (`vehicle1` a `vehicle16`) conectassem e adotassem papéis, os ajudantes referenciavam fixamente `assist_assemble(a1)` e todos os carros executavam `!all_at([vehicle2,vehicle3,vehicle4],workshop2)` depois de irem para `workshop1`, onde os ajudantes também iam. Como nenhum ajudante chegava a `workshop2`, nenhum carro passava dessa espera: no teste de dezembro de 2026, o carro `vehicle13` passou 474 passos da primeira simulação nesse aguardo, sem nenhum `assemble(material3)` nem entrega. O estado do código usado na demonstração ao vivo de 17/06/2016 não foi recuperado.
4. **Falta de autonomia energética e de socorro:** a rotina de recarga em `common-plans.asl` havia sido comentada porque qualquer parada intermediária em um `chargingStation` inviabilizava o agendamento por passo fixo, fazendo veículos ficarem sem bateria no meio das ruas.

---

## A Arquitetura de 2026: Quatro Esquadrões Cooperativos em Operação Contínua

Preservando o cenário clássico de 2016 intacto para fins históricos (`scenario1.jcm`), projetou-se em 2026 o modo **`--continuous`** (`conf/team-g1/continuous.jcm`, `src/org/organization-continuous.xml`, `src/usp/mapc/g1/agt/continuous/continuous_vehicle.asl` e `conf/team-g1-completescenario/2016-continuous-3sims.xml`). Nele, os **16 veículos** são divididos em **quatro esquadrões autônomos e independentes**, cada um composto por uma formação completa das quatro especialidades:

```mermaid
flowchart TD
    ORG["Organização Contínua Moise (organization-continuous.xml)"]
    S1["Esquadrão 1: vehicle1 (Carro Líder), vehicle2 (Drone), vehicle3 (Moto), vehicle4 (Caminhão)"]
    S2["Esquadrão 2: vehicle5 (Carro Líder), vehicle6 (Drone), vehicle7 (Moto), vehicle8 (Caminhão)"]
    S3["Esquadrão 3: vehicle9 (Carro Líder), vehicle10 (Drone), vehicle11 (Moto), vehicle12 (Caminhão)"]
    S4["Esquadrão 4: vehicle13 (Carro Líder), vehicle14 (Drone), vehicle15 (Moto), vehicle16 (Caminhão)"]
    POOL[" Quadro Dinâmico de Pedidos (pricedJob) + Catálogo de Receitas (product) "]

    ORG --> S1
    ORG --> S2
    ORG --> S3
    ORG --> S4

    S1 <-->|"Reserva distribuída sem colisão (.broadcast claiming_job / job_taken)"| POOL
    S2 <-->|"Reserva distribuída sem colisão (.broadcast claiming_job / job_taken)"| POOL
    S3 <-->|"Reserva distribuída sem colisão (.broadcast claiming_job / job_taken)"| POOL
    S4 <-->|"Reserva distribuída sem colisão (.broadcast claiming_job / job_taken)"| POOL
```

Cada esquadrão repete a seleção e a execução de `pricedJobs` durante a simulação de 1000 passos. O carro líder dá preferência à maior recompensa bruta entre os pedidos elegíveis. Os líderes anunciam a intenção de reservar pelo `.broadcast` e usam o número do esquadrão como desempate entre anúncios recebidos. Depois da confirmação ou desistência, o líder retira o anúncio provisório.

O modo contínuo usa estoques próprios em [Hannover](../../conf/team-g1-completescenario/helpers/2016/continuous-facilities-hannover.xml) e [Clausthal](../../conf/team-g1-completescenario/helpers/2016/continuous-facilities-clausthal.xml). Cada mapa oferece pelo menos quatro unidades de `tool2` e de `tool3`, necessárias aos quatro carros líderes e às quatro motocicletas. Os pedidos de preço fixo do modo contínuo estão em [Londres](../../conf/team-g1-completescenario/helpers/2016/continuous-jobs-london.xml) e em um [arquivo único para Hannover e Clausthal](../../conf/team-g1-completescenario/helpers/2016/continuous-jobs-single-storage.xml). Os dois arquivos têm os mesmos 20 pedidos distribuídos até o passo 990. Como Hannover e Clausthal têm só o armazém `storage1`, o arquivo único entrega todos os pedidos nele. O modo original continua usando os estoques e os pedidos de 2016.

---

## Seleção Dinâmica de Pedidos, Decomposição de Receitas, Recarga e Guincho

A inspeção direta do código-fonte oficial do servidor `1.3.2` (`ActionExecutor.java`) permitiu explorar mecânicas nativas valiosas do simulador e blindar a operação econômica e energética dos quatro esquadrões:

```mermaid
sequenceDiagram
    participant L as Carro Líder (ex: vehicle1 / a1)
    participant D as Drone (vehicle2)
    participant M as Moto (vehicle3)
    participant T as Caminhão (vehicle4)
    participant Srv as Servidor MASSim 1.3.2

    loop Operação Contínua (Passo 0 ao Passo 1000)
        Note over L,T: 1. Gestão Preventiva de Bateria e Socorro
        L->>Srv: Se carga baixa, calcula posto mais próximo e executa charge até 85% da bateria
        T->>Srv: Em caso de pane seca na rua, aciona call_breakdown_service

        Note over L,T: 2. Seleção Econômica e Proteção contra Preços Abusivos
        L->>L: Escolhe pricedJob livre, anuncia claiming_job e job_taken e filtra lojas caras via overpriced_shop (ex.: shop2)

        Note over L,T: 3. Compras Paralelas e Montagem Sincronizada na Oficina
        L-->>D: Enfileira tarefa (material1 / apoio com tool1)
        L-->>M: Enfileira tarefa (base2 / apoio com tool3)
        L-->>T: Enfileira tarefa (base3 / apoio de carga)
        par Execução no Mesmo Passo Exato (Alvo)
            L->>Srv: assemble(material3)
            D->>Srv: assist_assemble(a1)
            M->>Srv: assist_assemble(a1)
            T->>Srv: assist_assemble(a1)
        end

        Note over L,Srv: 4. Entregas Parciais Sucessivas e Novo Ciclo
        L->>Srv: goto(Storage) + deliver_job(JobId) -> Recompensa creditada ao concluir último item
    end
```

1. **Proteção financeira contra lojas abusivas:** ao visitar uma loja, o agente a marca como abusiva se o preço de `base1` passar de `25` e avisa os colegas, que passam a evitá-la (como a `shop2` de Londres, que cobra `50`), preservando o capital de giro da equipe.
2. **Entregas parciais nativas (`deliver_job`):** o servidor MASSim aceita entregas fracionadas no `storage` de um pedido, abatendo a quantidade entregue até que o último item seja depositado e toda a recompensa seja creditada — permitindo atender encomendas volumosas em múltiplas viagens sem exceder a capacidade de carga do Carro (`550`).
3. **Recarga proativa e serviço real de guincho (`call_breakdown_service`):** antes de iniciar deslocamentos longos com bateria baixa, qualquer veículo calcula por distância euclidiana o posto de recarga (`chargingStation`) mais próximo e permanece carregando até restabelecer sua autonomia. Caso algum veículo pesado esgote a carga em trânsito (`charge(0)`), a rotina `wait_tow` aciona a ação oficial `call_breakdown_service` (em vez de `continue`, que mantinha caminhões parados indefinidamente).

---

## As Duas Causas Profundas de Dessincronização Resolvidas na Montagem do Material 3

Mesmo após os pedidos de `material1` e `material2` já estarem fluindo continuamente, a montagem repetida do **`material3`** — que exige **os quatro veículos do esquadrão executando `assemble` e `assist_assemble` exatamente no mesmo passo `S` dentro da mesma oficina** — revelou dois problemas sutis de concorrência entre o **Jason**, o **CArtAgO** e o **`eismassim`**. A solução definitiva só veio após instrumentação e medição passo a passo em execução real:

```mermaid
flowchart TD
    PROB["Por Que assemble(material3) Falhava em Operação Contínua?"]
    C1["Causa 1 — Fila de Percepções Acumulada no EISArtifact (queued='yes')"]
    C2["Causa 2 — Dupla Intenção Concorrente nos Ajudantes (scheduling='yes')"]

    PROB --> C1
    PROB --> C2

    C1 --> E1["getAllPercepts() consumia só 1 item a cada 100ms; picos geravam atraso constante de 7 a 8 passos na Moto"]
    E1 --> S1["Solução em EISArtifact.java: laço while(true) drenando toda a fila até o passo mais recente"]

    C2 --> E2[".send(achieve, ...) abria 2ª intenção paralela após idle_worker_loop já ter enviado skip no passo S"]
    E2 --> E3["performAction bloqueava até S+1 e deslocava todas as ações futuras do ajudante em +1 passo"]
    E3 --> S2["Solução em continuous_vehicle.asl: fila única worker_task executada pela intenção principal + limpeza [source(_)]"]
```

### O Acúmulo Silencioso na Fila de Percepções do `EISArtifact`
Na configuração `eismassimconfig.xml`, a fila de percepções opera com `queued="yes"` (necessária para não perder eventos únicos de partida como `simStart` e `simEnd`). No `eismassim-2.8`, porém, cada chamada a `Entity.getAllPercepts()` retira **apenas um único pacote** da fila interna (`perceptsQueue.poll()`).

Como `EISArtifact.receiving()` lia apenas um pacote por iteração de `100 ms`, qualquer pequeno atraso inicial de inicialização ou pico de processamento fazia a fila acumular pacotes antigos que nunca esvaziavam: medições mostraram que a motocicleta (`vehicle3`) enxergava o `step(100)` com `791 ms` de atraso em relação ao líder — equivalente a **7 a 8 passos de defasagem constante**, fazendo seu `assist_assemble` ocorrer quando o líder já havia desistido!

**A correção em [EISArtifact.java](../../src/usp/mapc/g1/env/EISArtifact.java):** a leitura única dentro de `receiving()` foi substituída por um laço `while (true)` que consome todos os pacotes enfileirados disponíveis naquele instante, processando as transições sem perder `simStart`/`simEnd` e entregando imediatamente o passo atual ao agente. Nas medições pós-correção (165 amostras), o atraso entre os quatro membros do esquadrão caiu de `7–8 passos` para **`0` a `1` passo**.

### O Deslocamento de Passo por Intenções Concorrentes nos Ajudantes
Mesmo com todos os quatro veículos enxergando o mesmo `step(T)` na oficina, a auditoria revelou um segundo fenômeno notável: o Carro líder enviava `assemble(material3)` no passo `T` (recebendo `failed_tools`), enquanto os três ajudantes enviavam `skip` no passo `T` e só executavam `assist_assemble` no passo `T + 1` (recebendo `failed_counterpart`)!

A causa raiz estava na interação entre o modelo de múltiplas intenções concorrentes do **Jason** e o agendamento bloqueante (`scheduling="yes"`) do **`eismassim`**:
* enquanto aguardava ordens, cada ajudante rodava a intenção principal `idle_worker_loop`, que enviava `action(skip)` para gastar o passo `S`;
* quando o líder enviava uma ordem via `.send(Helper, achieve, prep_m3_...)`, o Jason criava imediatamente uma **segunda intenção concorrente** no mesmo passo `S`;
* ao tentar enviar uma segunda `action(...)` ainda durante o passo `S`, o método `Entity.performAction` do `eismassim` bloqueava a thread até a abertura do passo `S + 1` e consumia adiantado a cota de ação do passo seguinte — deixando o ajudante permanentemente deslocado em `+1 passo` em relação ao seu próprio gatilho `+step(...)`! Além disso, remoções de crenças como `-go_assist(...)` sem anotação `[source(_)]` não apagavam crenças originadas pelo líder, fazendo ajudantes repetirem alvos antigos.

**A correção em [continuous_vehicle.asl](../../src/usp/mapc/g1/agt/continuous/continuous_vehicle.asl):**
1. Todas as ordens recebidas pelos ajudantes (`order_m1`, `order_m2`, `order_base3`, `prep_m3_*`) foram transformadas em inserções de uma crença de fila (`+worker_task(...)`), consumida exclusivamente pela **única intenção** do `idle_worker_loop` (`!run_worker_task`), tornando impossível um agente disparar duas ações no mesmo passo.
2. Na troca de rodada, `+simEnd` encerra a intenção operacional da rodada anterior e limpa as crenças de coordenação, inclusive as recebidas de outros agentes (`[source(_)]`). Após `simStart`, cada veículo reinicia a rotina do próprio papel e readquire as ferramentas necessárias.

---

## Comparativo entre os modos original e contínuo

O impacto combinado do saneamento da infraestrutura e da nova arquitetura de esquadrões aparece claramente nos números medidos nas simulações automatizadas:

| Indicador de Operação | Equipe Original de 2016 (`scenario1.jcm`) | Equipe Contínua de 2026 (`continuous.jcm`) |
|---|---|---|
| **Veículos efetivamente produtivos** | No máximo 4 de 16 pelo desenho; nenhum no código preservado (carros presos em `workshop2`) | **16 de 16 veículos** (4 esquadrões paralelos) |
| **Comportamento após o 1º trabalho** | Entra em espera passiva (`!skip_forever`) | **Encadeia novos pedidos até o passo 1000** |
| **Seleção de trabalhos e receitas** | Pedido e receita predefinidos no plano | Seleção por `pricedJob/6`, com planos de produção específicos para os produtos esperados |
| **Autonomia de bateria e guincho** | Desativada / falha em `call_breakdown_service` | **Recarga preventiva + guincho operacional** |
| **Montagens de `material3` (teste curto ~540 passos)** | No máximo 1 tentativa pelo desenho; nenhuma no teste do código preservado | **10 montagens concluídas com 0 falhas de sincronia** |
| **Resultado histórico registrado** | Nenhuma entrega observada no cenário original de 500 passos | **17 entregas completas e 12 `material3` fabricados** na execução contínua registrada de 1000 passos |

## Evolução competitiva

As 17 entregas registram o funcionamento da operação contínua no cenário local. A [pontuação oficial](../contest-2016/README.md) depende do saldo final e do resultado diante da equipe adversária. Cada simulação rende 3 pontos para vitória com lucro líquido, 2 para vitória sem lucro líquido, 1 para empate e 0 para derrota. O saldo acumulado desempata a classificação. Entregas completas, custos e penalidades precisam ser acompanhados em conjunto.

### Primeira melhoria: margem e prazo na seleção de encomendas

O plano atual considera `pricedJob` livre com mais de 45 passos restantes e escolhe a maior recompensa bruta. A proposta é estimar, antes da reserva, o custo de compra e de outros insumos, o tempo de rota e recarga, e a espera para montagem cooperativa. Com margem de segurança para atrasos, os pedidos inviáveis seriam descartados. Entre os viáveis, a margem estimada por passo do recurso mais disputado orientaria a escolha. [Regra atual de seleção](../../src/usp/mapc/g1/agt/continuous/continuous_vehicle.asl)

Exemplo hipotético: dois pedidos expiram em 55 passos. Um paga `1000`, custa `600` e exige cerca de 60 passos. Outro paga `780`, custa `300` e exige 35 passos. O segundo cabe no prazo e tem margem estimada de `480`. A escolha evita comprometer capital e veículos com uma entrega que provavelmente expiraria.

```mermaid
flowchart LR
    P["Pedido livre"] --> E["Estimar custo, rota, recarga e montagem"]
    E --> D{"Entrega viável antes do prazo?"}
    D -->|Sim| M["Comparar margem estimada por passo"]
    D -->|Não| A["Avaliar outro pedido"]
    M --> R["Reservar e acompanhar a execução"]
```

### Próximos experimentos

| Melhoria | Mudança proposta | Como medir |
|---|---|---|
| Rotas e oficina | Escolher lojas, oficina e ponto de recarga pelo tempo de rota de cada veículo. Ajustar a previsão quando um ajudante atrasa. | Passos de deslocamento e espera, guinchos e montagens dentro do prazo. |
| Alocação entre esquadrões | Solicitar estimativas de prazo e capacidade aos veículos livres. Começar com a transferência de uma tarefa por vez, preservando a fila de execução por veículo. | Taxa de entregas completas, tempo ocioso e reservas duplicadas. |
| Últimos passos | Priorizar a conclusão de pedidos em curso e limitar novas compras que não poderão se converter em entregas. Avaliar leilões em um experimento separado. | Saldo final, gasto sem retorno, penalidades e pontos oficiais. |
| Instrumentação | Registrar por pedido os passos de reserva, compra, montagem, entrega e expiração, com custos e resultado. | Diferença entre previsão e execução, margem líquida e causas de falha. |

### Comparação com a PUCRS

A PUCRS venceu o torneio de 2016 com **33 de 36 pontos**. A solução publicada descreve alocação descentralizada inspirada no *Contract Net Protocol*, em que agentes apresentam propostas para executar tarefas. O [código da equipe](https://github.com/smart-pucrs/mapc2016-pucrs) permite estudar referências concretas de alocação, rotas e estratégia de fim de partida. [Resultados oficiais](https://multiagentcontest.org/publications/mapc2016.pdf#page=8) · [Artigo da equipe](https://www.inderscience.com/info/inarticle.php?artid=89595)

Para testar uma melhoria, comparar primeiro a variante com os quatro esquadrões atuais e, depois, com a implementação publicada pela PUCRS na tag `v1.0` de setembro de 2016. A referência para a comparação é o [commit `49c699c253b984f53fa47139a05dd499d5bcd676`](https://github.com/smart-pucrs/mapc2016-pucrs/tree/49c699c253b984f53fa47139a05dd499d5bcd676). Registrar a revisão de cada time e repetir as partidas com o mesmo motor, mapas, parâmetros e instâncias de cenário, usando as mesmas sementes quando disponíveis e alternando os lados. Usar a pontuação oficial e o saldo como resultados principais e as entregas completas como indicador operacional. A comparação direta com a PUCRS ainda precisa ser executada.

---

## Referências

AHLBRECHT, Tobias; DIX, Jürgen; FIEKAS, Niklas. Multi-Agent Programming Contest 2016. **International Journal of Agent-Oriented Software Engineering**, Olney, v. 6, n. 1, p. 58-85, 2018. Pré-impressão arquivada em: `docs/papers/mapc2016.pdf`.

BOISSIER, Olivier; BORDINI, Rafael H.; HÜBNER, Jomi F.; RICCI, Alessandro; SANTI, Andrea. Multi-agent oriented programming with JaCaMo. **Science of Computer Programming**, Amsterdam, v. 78, n. 6, p. 747-761, jun. 2013.

BORDINI, Rafael H.; HÜBNER, Jomi F.; WOOLDRIDGE, Michael. **Programming multi-agent systems in AgentSpeak using Jason**. Chichester: John Wiley & Sons, 2007.

RICCI, Alessandro; PIUNTI, Michele; VIROLI, Mirko. Environment programming in multi-agent systems: an artifact-based perspective. **Autonomous Agents and Multi-Agent Systems**, Dordrecht, v. 23, n. 2, p. 158-192, set. 2011.
