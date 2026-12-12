# O Multi-Agent Programming Contest 2016 (Cenário City)

Esta pasta reúne a documentação consolidada e o acervo oficial arquivado da 11ª edição do **Multi-Agent Programming Contest (MAPC 2016)**, organizada pelo grupo de Inteligência Computacional da **Clausthal University of Technology (TU Clausthal, Alemanha)** sob coordenação de Tobias Ahlbrecht, Jürgen Dix e Niklas Fiekas, com comitê diretor formado por Mehdi Dastani (Utrecht University), Jürgen Dix (TU Clausthal), Jomi Fred Hübner (UFSC) e Peter Novák (TU Delft).

> **Consulta visual em navegador:** a página autocontida **[index.html](index.html)** pode ser aberta localmente para navegar por todas as seções, tabelas de regras, atributos dos veículos, resultados oficiais e atalhos diretos para os PDFs originais desta pasta.

---

## Objetivo da Competição e O Que Se Espera das Equipes

O propósito central do MAPC é avaliar linguagens, plataformas e metodologias de programação orientada a agentes em problemas onde **coordenação descentralizada, autonomia e adaptação** oferecem ganhos reais frente a linguagens tradicionais (AHLBRECHT; DIX; FIEKAS, 2018).

Com base na chamada oficial (`downloads/cfp.txt`), no regulamento (`documents/CONTEST`) e na especificação do cenário (`documents/scenario.pdf`), esperava-se que cada equipe participante cumprisse **requisitos formais de competição** e **requisitos técnicos de engenharia dos agentes**:

```mermaid
flowchart TD
    REQ["O Que Se Espera de Uma Equipe no MAPC 2016"]
    FORM["1. Requisitos Formais de Participação (cfp.txt)"]
    TEC["2. Requisitos Funcionais e Técnicos dos Agentes (scenario.pdf / CONTEST)"]

    REQ --> FORM
    REQ --> TEC

    FORM --> F1["Inscrição formal com descrição técnica da arquitetura da equipe"]
    FORM --> F2["Aprovação na fase de qualificação (< 20% de timeouts 'noAction' em 200 passos)"]
    FORM --> F3["Disputa das partidas em tempo real conectada via TCP/XML aos servidores da TU Clausthal"]
    FORM --> F4["Entrega pública do código-fonte e submissão de artigo científico pós-torneio (IJAOSE)"]

    TEC --> T1["Coordenar 16 veículos heterogêneos (Carro, Drone, Moto e Caminhão) sobre grafos de ruas reais"]
    TEC --> T2["Avaliar rentabilidade e prazos de pedidos (pricedJobs e auctionJobs) frente aos custos de compra"]
    TEC --> T3["Planejar cadeias de suprimentos e sincronizar montagens cooperativas (assemble / assist_assemble)"]
    TEC --> T4["Gerenciar bateria (recarga preventiva e guincho) e recuperar-se da falha aleatória de 1% por ação"]
```

### Expectativas comportamentais essenciais
1. **Coordenação de papéis complementares:** nenhum veículo resolve tudo com eficiência — drones são rápidos mas têm pouca carga (`100`) e bateria curta (`250`), enquanto caminhões carregam muito (`3000`) mas se movem devagar (`speed=2`). Produtos avançados exigem que múltiplos agentes portando ferramentas e matérias-primas distintas executem `assemble` e `assist_assemble` **na mesma oficina e no mesmo passo**.
2. **Raciocínio econômico ativo (vedação à passividade):** ficar parado preserva o capital inicial (`50000`), mas concede menor pontuação em caso de vitória sem lucro (`2` pontos em vez de `3`) e perde para qualquer adversário que conclua trabalhos rentáveis. Por outro lado, comprar ferramentas ou insumos sem fechar entregas leva ao prejuízo líquido (como ocorreu em diversas partidas reais do torneio).
3. **Resiliência em tempo real:** toda ação sofre **1% de chance de falha aleatória (`failed_random`)**, os parâmetros de geração de produtos, lojas e pedidos não são revelados antes da partida, e os agentes devem responder dentro da janela de cada passo (qualificação exigia menos de 20% de ações perdidas `noAction`).

---

## Regras, Parâmetros Oficiais e Mecânicas do Cenário City

### Pontuação e Formato das Partidas (`documents/CONTEST`)
No torneio oficial, cada confronto direto entre duas equipes (*match*) consiste em **3 simulações** disputadas em mapas reais diferentes. Ao final de cada simulação de **1000 passos**, os pontos de torneio são atribuídos conforme o saldo financeiro final (`money`) em relação ao capital inicial (`seedCapital`):

| Resultado da Simulação | Condição de Saldo Final | Pontos Ganhos |
|---|---|---|
| **Vitória com lucro** | Maior saldo que o adversário **e** `money > seedCapital` | **3 pontos** |
| **Vitória sem lucro** | Maior saldo que o adversário **e** `money <= seedCapital` | **2 pontos** |
| **Empate** | Saldos finais idênticos entre as duas equipes | **1 ponto** |
| **Derrota** | Menor saldo final que o adversário | **0 pontos** |

Em caso de empate na pontuação total ao término de todos os confrontos do campeonato, o critério de desempate é a **soma acumulada do dinheiro final** obtido pela equipe em todas as simulações.

### Parâmetros Globais do Torneio Oficial

| Parâmetro | Valor de referência | Significado no simulador e exemplo |
|---|---|---|
| `steps` | `1000` | Limite de passos por simulação. Uma encomenda que exige mais passos do que restam no mapa não poderá ser concluída naquela simulação. |
| `seedCapital` | `50000` no torneio / `500000` nos cenários fixos locais | Saldo inicial compartilhado entre os 16 veículos. Uma compra de `200` no torneio deixa `49800` disponíveis para toda a equipe, se for a primeira despesa. |
| `proximity` | `0.0002` | Tolerância em coordenadas geográficas para interagir com uma instalação. Uma compra só pode ser feita quando o veículo estiver dentro da tolerância da loja. |
| `cellSize` | `0.001` | Espaçamento usado para discretizar rotas. No voo direto, por exemplo, o servidor divide o deslocamento do drone em pontos intermediários. |
| `serviceTime` | `25` passos | Espera pelo guincho após `call_breakdown_service`. Um caminhão que esgota a bateria pode perder 25 passos enquanto a encomenda continua com prazo correndo. |
| `serviceFee` | `500` | Custo do guincho debitado da equipe. Um saldo de `15000` passa para `14500` ao pagar o serviço, sem outras movimentações. |
| Falha aleatória | `1%` por ação | Uma ação válida pode retornar `failed_random`. Uma montagem que falha dessa forma exige nova tentativa, se ainda houver tempo. |
| Reembolso de ferramentas | `70%` do valor | Crédito calculado no fim da simulação pelas ferramentas em posse. Uma ferramenta de valor `1000` acrescenta `700` ao saldo final. |

### Atributos dos Quatro Papéis de Veículos (16 Agentes por Equipe)

| Papel (`Role`) | Velocidade (`speed`) | Capacidade de Carga (`load`) | Bateria (`battery`) | Deslocamento e Vocação Tática |
|---|---|---|---|---|
| **Car** (Carro) | `3` | `550` | `500` | Malha viária terrestre; equilíbrio versátil para coordenação e entregas médias |
| **Drone** | `5` | `100` | `250` | Voo direto em linha reta (ignora traçado de ruas); rápido para itens leves, mas exige recargas frequentes |
| **Motorcycle** (Motocicleta) | `4` | `300` | `350` | Malha viária terrestre; ágil para transporte intermediário de insumos e ferramentas |
| **Truck** (Caminhão) | `2` | `3000` | `1000` | Malha viária terrestre; grande autonomia e volume para matérias-primas pesadas e lotes grandes |

### Instalações Urbanas e Cadeia Logística

```mermaid
flowchart TD
    SHOP["Lojas (shop): vendem matérias-primas (base) e ferramentas (tool) com preços e estoques variáveis"]
    WS["Oficinas (workshop): local onde veículos montam produtos compostos (assemble + assist_assemble)"]
    CS["Estações de Recarga (chargingStation): recarregam baterias mediante fila e tarifa de energia"]
    ST["Armazéns (storage): recebem entregas parciais ou totais de trabalhos (deliver_job) e estocam itens"]
    DP["Descarte (dump): permite descartar itens indesejados para liberar espaço de carga"]

    SHOP -->|"Compra (buy)"| WS
    WS -->|"Produto montado"| ST
    CS -.->|"Autonomia energética (charge)"| SHOP
    CS -.->|"Autonomia energética (charge)"| WS
    ST -.->|"Excesso de carga"| DP
```

Os trabalhos disponíveis no mercado urbano dividem-se em três modalidades:
* **`pricedJob` (preço fixo):** gerado pelo sistema com recompensa fixa, armazém de destino, janela de passos (`begin` a `end`) e lista de produtos exigidos; a primeira equipe que completar a entrega integral recebe a recompensa.
* **`auctionJob` (leilão):** exige que as equipes enviem lances (`bid_for_job`) até o encerramento do leilão; vence quem ofertar o menor valor (abaixo de `maxBid`), assumindo o compromisso de entrega sob risco de multa em caso de descumprimento.
* **`postedJob` (criado por agentes):** trabalhos postados pelas próprias equipes na cidade (indistinguíveis dos gerados pelo sistema pelo formato aleatório de `job-id`).

---

## Histórico Detalhado da Edição 2016

### As Cinco Fases Históricas do MAPC (2005–2016)
Segundo o documento de abertura da organização (`downloads/cfp.txt`), a edição de 2016 marcou o retorno do campeonato após um ano de intervalo para consolidação da nova arquitetura urbana:

1. **2005 (1ª Fase — Coleta de Comida em Grade):** agentes coletavam recursos em uma grade bidimensional e os levavam a um depósito, ainda sem servidor centralizado online.
2. **2006–2007 (2ª Fase — Garimpeiros de Ouro / *Gold Miners*):** introdução da arquitetura cliente-servidor online (`MASSim`) com apuração automática de vencedores.
3. **2008–2010 (3ª Fase — Pastoreio / *Cows and Cowboys*):** coordenação espacial em grupo para conduzir rebanhos até currais sob interferência adversária.
4. **2011–2014 (4ª Fase — Agentes em Marte / *Agents on Mars*):** equipes heterogêneas com papéis especializados (exploradores, reparadores, sabotadores, sentinelas e inspetores) dominando zonas de valor em grafos topológicos.
5. **2015–2016 (5ª Fase — Agentes na Cidade / *Agents in the City*):** salto para grafos viários reais do OpenStreetMap com 16 veículos por equipe, economia de mercado, manufatura cooperativa e gestão de bateria.

### Cronograma Oficial e Evolução do Simulador em 2016

```mermaid
flowchart TD
    C1["Janeiro de 2016 — Lançamento preliminar MASSim 2016-1.0 + eismassim 2.7 (16 agentes e call_breakdown_service)"]
    C2["23 de Junho de 2016 — Pacote final da competição e correções 1.1 / 1.2 (reembolso de 70% de tools e arquivo CONTEST)"]
    C3["Até 31 de Julho de 2016 — Fase de testes individuais das equipes"]
    C4["01 a 15 de Agosto de 2016 — Inscrições oficiais e testes de conexão sob demanda (09 a 21/08)"]
    C5["01 e 02 de Setembro de 2016 — Qualificação oficial em Londres (200 passos, meta < 20% noAction)"]
    C6["09 de Setembro de 2016 — Versão definitiva MASSim 2016-1.3.2 + eismassim 2.8 (correção de seedCapital, storage e guincho)"]
    C7["12 e 13 de Setembro de 2016 — Torneio Mundial (3 mapas por confronto: London, Hannover e San Francisco)"]
    C8["31 de Outubro de 2016 — Submissão dos artigos científicos das equipes para edição especial do IJAOSE"]

    C1 --> C2
    C2 --> C3
    C3 --> C4
    C4 --> C5
    C5 --> C6
    C6 --> C7
    C7 --> C8
```

### Equipes Inscritas e Classificação Final Oficial

Seis equipes universitárias e independentes registraram-se oficialmente para a edição de 2016:
* **PUCRS** (*Pontifícia Universidade Católica do Rio Grande do Sul*, Brasil) — Plataforma: **JaCaMo**;
* **Flisvos-2016** (Grécia) — Plataforma: **Python**;
* **lampe** (*Technische Universität Clausthal*, Alemanha) — Plataforma: **C++**;
* **Python-DTU** (*Technical University of Denmark*, Dinamarca) — Plataforma: **Python**;
* **BathTUB** (*Technische Universität Berlin*, Alemanha) — Plataforma: **JIAC**;
* **LTI-USP** (*Universidade de São Paulo*, Brasil) — Plataforma: **JaCaMo** *(retirou-se na etapa de qualificação)*.

As cinco equipes qualificadas disputaram um campeonato de pontos corridos nos dias **12 e 13 de setembro de 2016**, jogando três simulações por partida nos mapas reais de **Londres** (`Sim 1`), **Hannover** (`Sim 2`) e **San Francisco** (`Sim 3`). A equipe brasileira **PUCRS**, programada em **JaCaMo**, sagrou-se campeã mundial invicta em confrontos:

| Colocação | Equipe | Instituição / País | Linguagem / Plataforma | Pontuação Final |
|---|---|---|---|---|
| **1º lugar** | **PUCRS** | PUC do Rio Grande do Sul (Brasil) | **JaCaMo** | **33 pontos** |
| **2º lugar** | **Flisvos-2016** | Participante independente (Grécia) | Python | **30 pontos** |
| **3º lugar** | **lampe** | TU Clausthal (Alemanha) | C++ | **12 pontos** |
| **4º lugar** | **Python-DTU** | Technical University of Denmark (Dinamarca) | Python | **6 pontos** |
| **5º lugar** | **BathTUB** | TU Berlin (Alemanha) | JIAC | **5 pontos** |

*(Dias após o encerramento oficial, três equipes ainda realizaram partidas amistosas de revanche com ajustes pós-torneio — vencidas por Flisvos-2016 contra lampe e PUCRS por 9:0, e por PUCRS contra lampe por 9:0).*

---

## Inventário do Acervo Oficial Arquivado

O inventário reúne os arquivos oficiais preservados e o portal local criado para consultá-los. O manifesto [SHA256SUMS](SHA256SUMS) registra o SHA-256 esperado dos originais arquivados e de outros itens do acervo, como o mapa de San Francisco.

| Caminho Local | Descrição do Documento Original |
|---|---|
| [index.html](index.html) | Portal HTML local estruturado por seções para consulta rápida e navegação pelos PDFs |
| [documents/scenario.pdf](documents/scenario.pdf) | Especificação completa do cenário *Agents in the City* (12 páginas) |
| [documents/CONTEST](documents/CONTEST) | Parâmetros oficiais de torneio, pontuação, atributos dos veículos e regras de desempate |
| [documents/CHANGELOG](documents/CHANGELOG) | Registro histórico detalhado de todas as versões do simulador (`2011-1.0.1` a `2016-1.3.2`) |
| [documents/protocol.pdf](documents/protocol.pdf) | Especificação do protocolo XML sobre TCP entre agentes e servidor MASSim |
| [documents/eismassim.pdf](documents/eismassim.pdf) | Manual técnico do adaptador `eismassim` (EIS) |
| [documents/massim-server.pdf](documents/massim-server.pdf) | Manual de configuração e operação do servidor MASSim |
| [documents/javaagents.pdf](documents/javaagents.pdf) | Documentação do pacote base `javaagents` usado no Time B |
| [documents/readmefirst.pdf](documents/readmefirst.pdf) | Guia introdutório do pacote distribuído aos competidores |
| [downloads/cfp.txt](downloads/cfp.txt) | Chamada oficial de participação (*Call for Participation*), fases históricas e comitê |
| [downloads/registration.pdf](downloads/registration.pdf) | Formulário e instruções oficiais de inscrição de equipes |
| [downloads/qualification-results.tar.gz](downloads/qualification-results.tar.gz) | Replays XML oficiais da rodada de qualificação (01/09/2016) |
| [downloads/statistics-1.0.zip](downloads/statistics-1.0.zip) | Utilitário oficial de geração de estatísticas pós-partida |
| [site/mapc2016-scenario.html](site/mapc2016-scenario.html) | Cópia arquivada da página oficial do cenário de 2016 |
| [../papers/mapc2016.pdf](../papers/mapc2016.pdf) e [../papers/preface-prelim.pdf](../papers/preface-prelim.pdf) | Artigo oficial dos organizadores analisando a edição de 2016 e prefácio preliminar |

### Como verificar o acervo com SHA-256

SHA-256 calcula um identificador de 64 caracteres hexadecimais com base nos bytes de um arquivo. A comparação com o manifesto indica se a cópia local corresponde à versão catalogada. Um resultado diferente indica alteração, corrupção ou uma versão diferente do arquivo. A verificação depende da confiança no manifesto usado como referência.

Em um ambiente com GNU `sha256sum`, executar na raiz do repositório:

```bash
cd docs/contest-2016
sha256sum -c --ignore-missing SHA256SUMS
```

A opção `--ignore-missing` permite verificar os arquivos disponíveis em um clone. A ausência prevista no manifesto é a do [pacote oficial opcional](https://multiagentcontest.org/2016/massim-2016-1.3.2-bin.tar.xz). Com o pacote em `downloads/massim-2016-1.3.2-bin.tar.xz`, executar `sha256sum -c SHA256SUMS` no mesmo diretório para exigir todos os itens do manifesto.

No PowerShell, a conferência de um arquivo pode ser feita comparando a saída de `Get-FileHash` com o valor registrado na linha correspondente:

```powershell
Get-FileHash -Algorithm SHA256 -LiteralPath docs/contest-2016/documents/scenario.pdf
```

---

## Referências

AHLBRECHT, Tobias; DIX, Jürgen; FIEKAS, Niklas. Multi-Agent Programming Contest 2016. **International Journal of Agent-Oriented Software Engineering**, Olney, v. 6, n. 1, p. 58-85, 2018. Pré-impressão arquivada em: `docs/papers/mapc2016.pdf`.

CARDOSO, Rafael Cauê; PEREIRA, Ramon Fraga; KRZISCH, Guilherme; MAGNAGUAGNO, Maurício Cecílio; BASÉGIO, Túlio; MENEGUZZI, Felipe. Team PUCRS: a decentralised multi-agent solution for the agents in the city scenario. **International Journal of Agent-Oriented Software Engineering**, Olney, v. 6, n. 1, p. 3-34, 2018.

CLAUSTHAL UNIVERSITY OF TECHNOLOGY. **The Multi-Agent Programming Contest 2016: Agents in the City — Official Documentation Archive**. Clausthal-Zellerfeld: Department of Informatics, TU Clausthal, 2016. Acervo local em: `docs/contest-2016/`.
