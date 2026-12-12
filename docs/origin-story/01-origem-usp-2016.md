# Capítulo 1 — A Origem na Pós-Graduação da USP (Maio a Julho de 2016)

## A Disciplina PCS-5703 — Sistemas Multiagentes

Este projeto nasceu no primeiro semestre de **2016** dentro da disciplina de pós-graduação **PCS-5703 — Sistemas Multiagentes** (frequentemente referida pela sigla **SMA**), oferecida pelo Departamento de Engenharia de Computação e Sistemas Digitais (PCS) no Programa de Pós-Graduação em Engenharia Elétrica da **Escola Politécnica da Universidade de São Paulo (Poli-USP)**.

A disciplina era ministrada conjuntamente pelo **Prof. Dr. Jaime Simão Sichman** — um dos coautores originais do modelo organizacional **MOISE+** (HÜBNER; SICHMAN; BOISSIER, 2007) — e pela **Profa. Dra. Anarosa Alves Franco Brandão**. O objetivo pedagógico do curso consistia em unir os fundamentos teóricos de Sistemas Multiagentes (raciocínio deliberativo, percepção e ação, formação de coalizões, negociação automatizada e modelos organizacionais normativos) à construção prática de uma sociedade de agentes autônomos capaz de operar em um ambiente dinâmico e competitivo.

Ao longo de maio e junho de 2016, a avaliação da disciplina combinou três frentes complementares:

```mermaid
flowchart TD
    DISC["PCS-5703 — Sistemas Multiagentes (1º Semestre de 2016)"]
    E1["1. Texto Colaborativo em Aula (Entregue em 11/05/2016)"]
    E2["2. Seminário de Artigo Científico (Entregue em 18/05/2016)"]
    E3["3. Exercício Prático 2 — Equipe MAPC 2016 (Apresentado em 17/06/2016)"]

    DISC --> E1
    DISC --> E2
    DISC --> E3
```

1. **Texto colaborativo em aula (entregue em 11/05/2016):** redação de *A Importância do Ambiente para o Desenvolvimento de Sistemas Multiagentes*, iniciada na aula de 04/05/2016. A análise relacionou dois artigos científicos da bibliografia da disciplina e foi estruturada em introdução, conceitos, relação entre as abordagens, dois eixos de análise e referências bibliográficas.
2. **Seminário sobre artigo científico (proposta em 06/05/2016 e entrega final em 18/05/2016):** apresentação e discussão crítica do artigo *"A Semantic Framework for Socially Adaptive Agents: Towards Strong Norm Compliance"*, publicado na conferência internacional *AAMAS 2015* (VAN RIEMSDIJK et al., 2015), que investigava justamente como agentes autônomos adaptam seu comportamento diante de normas sociais e organizacionais.
3. **Exercício Prático 2 (maio a junho de 2016):** desenvolvimento de uma equipe funcional em **JaCaMo** para enfrentar o cenário logístico urbano da edição de 2016 do **Multi-Agent Programming Contest (MAPC)**, com potencial de posterior inscrição oficial na competição internacional.

---

## O Desafio do Multi-Agent Programming Contest 2016 (Cenário City)

Criado em 2005 e organizado pela **Clausthal University of Technology (TU Clausthal, Alemanha)**, o **Multi-Agent Programming Contest** é a principal competição anual dedicada a avaliar linguagens, arquiteturas e metodologias de programação orientada a agentes frente a problemas complexos de coordenação distribuída (AHLBRECHT; DIX; FIEKAS, 2018).

Na 11ª edição (**MAPC 2016**), o torneio utilizou o cenário **"Agents in the City"**: duas equipes de **16 veículos heterogêneos** (carros, drones, motocicletas e caminhões) circulam pelas ruas reais de uma cidade modelada a partir do OpenStreetMap, gerenciando capital compartilhado, comprando matérias-primas e ferramentas em lojas, reunindo-se em oficinas para montar produtos compostos, recarregando baterias em postos elétricos, acionando serviço de guincho em caso de pane seca (`call_breakdown_service`) e entregando encomendas (`pricedJobs` de preço fixo e `auctionJobs` disputados em leilão) dentro do prazo para acumular o maior saldo financeiro ao fim de 1000 passos. As regras também previam penalização para equipes excessivamente passivas, exigindo ação efetiva no mapa.

---

## O Grupo 1 e a Colaboração Entre Grupos da Turma

O repositório original (`mapc-g1-pcs5703`) foi desenvolvido pelo **Grupo 1**, com participação da pós-graduação da Escola Politécnica (Poli-USP) e do Instituto de Matemática e Estatística (IME-USP).

Cada grupo entregava uma implementação e uma estratégia próprias. Em maio de 2016, a colaboração entre grupos incluiu reuniões na Poli-USP e no IME-USP e trocas no fórum da competição. Foram compartilhados o pacote `base-team-v2a` (laboratório LIP6 e comunidade JaCaMo), procedimentos de importação no Eclipse, exemplos de configuração organizacional em XML de edições anteriores e métodos para interpretar as coordenadas enviadas pelo servidor.

---

## Decisões de Arquitetura e Estratégia (O Que Foi Escolhido e Por Quê)

A integração de 16 agentes ao servidor MASSim via XML/TCP foi organizada em quatro decisões:

```mermaid
flowchart TD
    BASE["Ponto de Partida: Pacote Preliminar MASSim 2016 + base-team"]
    D1["Decisão 1 — Isolar Servidor/Monitor do Código JaCaMo (agt, env, org)"]
    D2["Decisão 2 — Descartar Passividade e Focar em Trabalhos de Preço Fixo (pricedJobs)"]
    D3["Decisão 3 — Priorizar a Montagem Cooperativa do Material 3 (4 Papéis Integrados)"]
    D4["Decisão 4 — Adiar Leilões (auctionJobs) e Múltiplos Esquadrões para Trabalhos Futuros"]

    BASE --> D1
    D1 --> D2
    D2 --> D3
    D3 --> D4
```

### Separação Arquitetural para o JaCaMo
Partindo do esqueleto de referência de edições anteriores (`base-team`), o Grupo 1 decidiu desacoplar nitidamente a infraestrutura fornecida pelos organizadores (servidor MASSim, monitor gráfico e time Java base) da inteligência da equipe USP. O código próprio foi estruturado nas três dimensões clássicas do **JaCaMo** (BOISSIER et al., 2013):
* **Agentes (`src/usp/mapc/g1/agt/`):** raciocínio BDI modularizado em AgentSpeak (`vehicle.asl`, regras dedutivas AgentSpeak em `common-rules.asl`, utilitários em `common-plans.asl`, ações tolerantes a falhas em `actions.asl` e planos específicos por veículo);
* **Ambiente (`src/usp/mapc/g1/env/`):** encapsulamento da biblioteca `eismassim` dentro do artefato CArtAgO `EISArtifact.java` e tradução sintática bidirecional em `Translator.java`;
* **Organização (`src/org/organization.xml`):** modelagem explícita dos quatro papéis (`car`, `drone`, `motorcycle` e `truck`), suas missões e normas de obrigação no modelo MOISE+.

### Foco em Trabalhos de Preço Fixo e na Cadeia Cooperativa do Material 3
Movimentações mal planejadas e compras erradas geram prejuízo rápido, como ocorreu com várias equipes reais do torneio que terminaram partidas no vermelho. Ainda assim, a passividade foi descartada: o regulamento previa perda de pontos para equipes passivas e o objetivo acadêmico era demonstrar coordenação multiagente genuína. A equipe definiu então um alvo claro:
* focar nos **trabalhos de preço fixo (`pricedJobs`)**, cuja recompensa e lista de itens requeridos já são conhecidas de antemão sem depender de precificação competitiva;
* demonstrar de ponta a ponta a cadeia logística mais exigente do cenário: a **compra distribuída de matérias-primas e ferramentas seguida da montagem cooperativa e entrega do `material3`**, produto que nenhum veículo consegue fabricar sozinho por exigir simultaneamente múltiplos insumos intermediários (`material1`, `base2`, `base3`) e três ferramentas distintas (`tool1`, `tool2`, `tool3`) reunidas na mesma oficina no mesmo passo de simulação;
* postergar conscientemente os **trabalhos de leilão (`auctionJobs`)** e a troca dinâmica de papéis para trabalhos futuros, garantindo uma entrega sólida e demonstrável dentro do calendário da disciplina.

### Superação das Falhas de Infraestrutura
Durante os testes cruzados entre as máquinas dos integrantes em maio e início de junho de 2016, surgiram entraves práticos importantes:
* **Atualização das bibliotecas da competição:** os primeiros pacotes distribuídos apresentavam divergências com a documentação preliminar e dificuldades em execuções distribuídas, levando o grupo a atualizar `agentcontest` e `eismassim` dentro da árvore do projeto;
* **Correção da falha em `conf/team-g1/actionconf`:** em 3 de junho de 2016, foi constatado em um clone limpo que o `SimpleAgent` lançava uma exceção ao criar arquivos de configuração em tempo de execução. O código não criava o diretório pai, que ficava ausente no clone porque o Git não versiona diretórios vazios. A falha foi corrigida com o versionamento da estrutura necessária.

---

## A Apresentação Final de 17 de Junho de 2016 e os Entregáveis

A apresentação oficial do Grupo 1 para os professores Jaime Simão Sichman e Anarosa Alves Franco Brandão ocorreu na **sexta-feira, 17 de junho de 2016, no Período 5 (das 13h00 às 14h30)**. O material visual de 9 slides foi estruturado coletivamente e dividido da seguinte forma:

| Seção da apresentação | Extensão | Conteúdo apresentado |
|---|---|---|
| **1. Metodologia** | 2 slides | Análise do código-base de referência, levantamento dos recursos mínimos (classes de percepção, ação e integração) e pesquisa de projetos correlatos de edições anteriores. |
| **2. Infraestrutura** | 1 slide | Testes com arquivos de configuração, atualização das bibliotecas do simulador e registro das lacunas de documentação e falhas em testes distribuídos. |
| **3. Subprodutos de Engenharia** | 3 slides | Mapeamento do fluxo de arquivos, diagramas das especificações estrutural e funcional do MOISE no Microsoft Visio e separação de pacotes para o JaCaMo. |
| **4. Estratégia e Demonstração** | 2 slides | Fundamentação da estratégia de `pricedJobs`, coordenação dos quatro veículos para fabricar `material3` e demonstração ao vivo. |
| **5. Trabalhos Futuros** | 1 slide | Proposta de suporte a leilões (`auctionJobs`), novas heurísticas decisórias, múltiplos papéis dinâmicos e continuidade do código em turmas seguintes. |

Além da apresentação oral e da demonstração funcional, o Grupo 1 entregou um **artigo técnico descritivo da equipe**, formatado sobre o *Registration Template* oficial do MAPC 2016.

O material preparatório de 15/06/2016 incluiu um rascunho de slides e diagramas das especificações estrutural, funcional e normativa da equipe, desenhados no Microsoft Visio. Os [exemplos de especificação estrutural e funcional do Moise](artifacts-2016/README.md), usados como modelo visual, integram o acervo do repositório.

Os slides finais e o artigo da equipe não foram localizados no acervo.

---

## O Convite para a Competição Internacional e o Hiato de Dez Anos

Em **6 de julho de 2016**, foi discutida a proposta do Prof. Dr. Jaime Simão Sichman de inscrever a equipe no torneio. O prazo de inscrição terminava em agosto, a qualificação ocorreu em 1º e 2 de setembro e o torneio ocorreu entre 12 e 15 de setembro de 2016.

O código-fonte foi disponibilizado ao grupo para continuidade do trabalho. Segundo os registros da TU Clausthal, a equipe **LTI-USP**, também baseada em **JaCaMo**, foi inscrita na edição de 2016 e retirou-se na qualificação. A equipe **PUCRS**, que também utilizou JaCaMo, venceu o torneio.

A fotografia original de código do Grupo 1 permaneceu então guardada exatamente como havia sido encerrada em meados de 2016 — até ser reaberta dez anos depois, em dezembro de 2026, não apenas para voltar a funcionar sem erros em máquinas modernas, mas para finalmente concretizar a operação autônoma contínua que havia ficado nos slides de "Trabalhos Futuros".

---

## Referências

AHLBRECHT, Tobias; DIX, Jürgen; FIEKAS, Niklas. Multi-Agent Programming Contest 2016. **International Journal of Agent-Oriented Software Engineering**, Olney, v. 6, n. 1, p. 58-85, 2018. Pré-impressão arquivada em: `docs/papers/mapc2016.pdf`.

BOISSIER, Olivier; BORDINI, Rafael H.; HÜBNER, Jomi F.; RICCI, Alessandro; SANTI, Andrea. Multi-agent oriented programming with JaCaMo. **Science of Computer Programming**, Amsterdam, v. 78, n. 6, p. 747-761, jun. 2013.

HÜBNER, Jomi F.; SICHMAN, Jaime Simão; BOISSIER, Olivier. Developing organised multiagent systems using the MOISE+ model: programming issues at the system and agent levels. **International Journal of Agent-Oriented Software Engineering**, Olney, v. 1, n. 3/4, p. 370-395, 2007.

VAN RIEMSDIJK, M. Birna; DENNIS, Louise A.; FISHER, Michael; HINDENACH, Koen V.; JONKER, Catholijn M. A semantic framework for socially adaptive agents: towards strong norm compliance. In: INTERNATIONAL CONFERENCE ON AUTONOMOUS AGENTS AND MULTIAGENT SYSTEMS (AAMAS), 14., 2015, Istanbul. **Proceedings** [...]. Richland: International Foundation for Autonomous Agents and Multiagent Systems (IFAAMAS), 2015. p. 423-432.
