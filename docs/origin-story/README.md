# História de Origem e Evolução do Projeto (2016–2026)

O projeto teve origem na disciplina de pós-graduação **PCS-5703 — Sistemas Multiagentes**, da **Universidade de São Paulo (USP)**, no primeiro semestre de **2016**.

Dez anos depois, em **dezembro de 2026**, um dos integrantes do Grupo 1, hoje responsável por este repositório, revisitou o projeto para melhorar a implementação e documentar o trabalho. O objetivo foi facilitar a reutilização do código em projetos futuros e divulgar os recursos do **JaCaMo**. Os capítulos registram as decisões da implementação original, a apresentação de 2016 e as mudanças que permitiram executar os quatro esquadrões contínuos em **OpenJDK 21 LTS**.

---

## Linha do Tempo de Uma Década

```mermaid
flowchart TD
    M1["Maio de 2016 — Fundamentos em PCS-5703 (Poli-USP)"]
    M2["Maio a Junho de 2016 — Construção da Equipe do Grupo 1 em JaCaMo"]
    M3["17 de Junho de 2016 — Apresentação Final, Demonstração do Material 3 e Artigo"]
    M4["Julho a Setembro de 2016 — Convite para o Torneio Mundial e Hiato do Código"]
    M5["Dezembro de 2026 — Saneamento para Java 21, Gradle Wrapper e Motor Oficial 1.3.2"]
    M6["Dezembro de 2026 — Quatro Esquadrões Contínuos e Sincronismo Exato de Passo"]

    M1 --> M2
    M2 --> M3
    M3 --> M4
    M4 -->|"Dez anos de evolução da plataforma Java"| M5
    M5 --> M6
```

---

## Roteiro de Leitura dos Capítulos

1. **[Capítulo 1 — A Origem na Pós-Graduação da USP (Maio a Julho de 2016)](01-origem-usp-2016.md)**
   O contexto da disciplina **PCS-5703 — Sistemas Multiagentes**, ministrada por Jaime Simão Sichman e Anarosa Alves Franco Brandão, a formação do **Grupo 1**, a colaboração entre grupos da turma, as decisões de arquitetura e estratégia, a apresentação de 17/06/2016 e o convite para o torneio internacional.
2. **[Capítulo 2 — Dez Anos Depois: Evolução Tecnológica e Escolhas Arquiteturais (2016 vs. 2026)](02-comparativo-2016-vs-2026.md)**
   Comparação direta e objetiva das mudanças tecnológicas que impactam o projeto: **Java 8 vs. Java 21 LTS**, **Apache Ant vs. Apache Maven vs. Gradle Wrapper**, migração para **UTF-8**, atualização do servidor **MASSim** (`1.0` → `1.3.2`), funcionamento do **roteamento urbano com OpenStreetMap e GraphHopper** (e como reutilizá-lo em novos sistemas) e panorama atual do ecossistema **JaCaMo**.
3. **[Capítulo 3 — Diagnóstico e Saneamento Técnico da Plataforma (2026)](03-diagnostico-e-saneamento-2026.md)**
   Catálogo descritivo de todas as falhas encontradas após dez anos — no sistema de build, na codificação de caracteres, nos parâmetros de configuração do servidor, nos mapas e nos monitores gráficos — acompanhado das soluções implementadas e validadas por testes automatizados.
4. **[Capítulo 4 — Da Prova de Conceito aos 4 Esquadrões Contínuos (Por Que Funciona Melhor em 2026)](04-operacao-continua-e-sincronia-2026.md)**
   Limitações do código de 2016, organização em **quatro esquadrões**, correções de sincronização na montagem do `material3` e [propostas de evolução competitiva](04-operacao-continua-e-sincronia-2026.md#evolução-competitiva), com critérios de comparação com a PUCRS.

Para estudar em profundidade os três pilares conceituais e práticos do framework utilizado pela equipe (**Jason**, **CArtAgO/EIS** e **Moise**), a consulta pode ser feita na documentação irmã em [../architecture/README.md](../architecture/README.md). As regras e o histórico oficial do campeonato internacional organizado pela TU Clausthal estão em [../contest-2016/README.md](../contest-2016/README.md).

---

## Referências

AHLBRECHT, Tobias; DIX, Jürgen; FIEKAS, Niklas. Multi-Agent Programming Contest 2016. **International Journal of Agent-Oriented Software Engineering**, Olney, v. 6, n. 1, p. 58-85, 2018. Pré-impressão arquivada em: `docs/papers/mapc2016.pdf`.

BOISSIER, Olivier; BORDINI, Rafael H.; HÜBNER, Jomi F.; RICCI, Alessandro; SANTI, Andrea. Multi-agent oriented programming with JaCaMo. **Science of Computer Programming**, Amsterdam, v. 78, n. 6, p. 747-761, jun. 2013.

BORDINI, Rafael H.; HÜBNER, Jomi F.; WOOLDRIDGE, Michael. **Programming multi-agent systems in AgentSpeak using Jason**. Chichester: John Wiley & Sons, 2007.

HÜBNER, Jomi F.; SICHMAN, Jaime Simão; BOISSIER, Olivier. Developing organised multiagent systems using the MOISE+ model: programming issues at the system and agent levels. **International Journal of Agent-Oriented Software Engineering**, Olney, v. 1, n. 3/4, p. 370-395, 2007.

RICCI, Alessandro; PIUNTI, Michele; VIROLI, Mirko. Environment programming in multi-agent systems: an artifact-based perspective. **Autonomous Agents and Multi-Agent Systems**, Dordrecht, v. 23, n. 2, p. 158-192, set. 2011.
