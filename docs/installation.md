# Instalação e execução do MAPC 2016

O projeto roda no **Windows nativo** e no **Ubuntu**. A execução usa **Git** para clonar e atualizar o código, **JDK 21** para compilar e executar, e **Gradle Wrapper** para acionar o servidor e os times. O Wrapper e os JARs necessários já fazem parte do repositório. A primeira execução do Wrapper precisa de acesso à internet para baixar o Gradle.

| Componente | Quando é necessário |
|---|---|
| Git com suporte a SHA-256 e JDK 21 completo | Em ambos os sistemas. `javac -version` deve indicar a versão 21. |
| Sessão gráfica | Para os consoles dos times e o monitor desktop. No Ubuntu sem sessão gráfica, `xvfb-run` fornece uma tela virtual aos times. |
| Python 3 | Para o monitor web. |
| Bash, `xvfb-run`, `xauth` e `setsid` | Para o script de execução integrada no Ubuntu ou no WSL. |
| Apache Ant | Para usar o build alternativo. O fluxo deste guia usa Gradle. |

## Windows nativo

No PowerShell, instalar o [Git para Windows](https://git-scm.com/install/windows) e o [Eclipse Temurin JDK 21](https://adoptium.net/installation/windows/):

```powershell
winget install --id Git.Git --exact --source winget
winget install --id EclipseAdoptium.Temurin.21.JDK --exact --source winget
```

Para usar o monitor web, instalar o [Python 3 para Windows](https://www.python.org/downloads/windows/) e disponibilizar o comando `python` no `PATH`. Abrir um PowerShell novo e conferir as versões:

```powershell
git --version
java -version
javac -version
# Se for usar o monitor web:
python --version
```

Se houver mais de um Java instalado, apontar `JAVA_HOME` para a pasta real do **JDK 21**, sem o sufixo `bin`. Exemplo para a sessão atual do PowerShell:

```powershell
$env:JAVA_HOME = 'C:\caminho\para\jdk-21'
$env:Path = "$env:JAVA_HOME\bin;$env:Path"
```

No diretório que receberá o projeto, clonar e compilar:

```powershell
git clone https://github.com/bertassi/mapc-2016.git
cd mapc-2016
.\gradlew.bat classes
```

### Rodar no Windows

Abrir três terminais PowerShell na raiz do projeto e executar um comando por terminal, na ordem abaixo:

| Terminal | Comando |
|---|---|
| 1. Servidor | `.\gradlew.bat server -Pcontinuous` |
| 2. Time A (JaCaMo) | `.\gradlew.bat timeA -Pcontinuous` |
| 3. Time B (Java) | `.\gradlew.bat timeB` |

Quando o terminal do servidor registrar as **32 autenticações**, pressionar **Enter** nesse terminal. Para o modo original, omitir `-Pcontinuous` no servidor e no Time A.

## Ubuntu

Em um terminal Ubuntu 24.04, instalar as dependências do fluxo principal:

```bash
sudo apt update
sudo apt install git openjdk-21-jdk
```

Para a execução integrada, instalar a tela virtual, a autenticação X11 e o pacote que fornece `setsid`. O Python 3 cobre o monitor web:

```bash
sudo apt install xvfb xauth util-linux python3
```

Clonar, entrar no projeto e conferir a compilação:

```bash
git --version
java -version
javac -version
git clone https://github.com/bertassi/mapc-2016.git
cd mapc-2016
./gradlew classes
```

### Rodar no Ubuntu

Com as dependências da execução integrada instaladas, o script inicia os dois times, aguarda as 32 autenticações e dá a largada:

```bash
./tools/smoke-test.sh                     # Validação rápida do cenário original
./tools/smoke-test.sh --continuous --web  # Quatro esquadrões com monitor web
```

Com `--web`, abrir `http://127.0.0.1:8765`. A opção `--keep` preserva a pasta temporária com os logs da rodada. Para usar o monitor desktop pelo script, trocar `--web` por `--monitor` em uma sessão gráfica.

Para rodar em terminais separados, usar `./gradlew server -Pcontinuous`, `./gradlew timeA -Pcontinuous` e `./gradlew timeB`. Pressionar **Enter** após as 32 autenticações no terminal do servidor. Em ambiente sem desktop, prefixar os comandos dos times com `xvfb-run -a`.

## Visualização e encerramento manual

- **Monitor desktop:** após o primeiro passo aparecer no terminal do servidor, executar `.\gradlew.bat monitor` no Windows ou `./gradlew monitor` no Ubuntu.
- **Monitor web:** com Python 3 instalado, executar `python tools/web-monitor.py 8765 xmls` no Windows ou `python3 tools/web-monitor.py 8765 xmls` no Ubuntu. Abrir `http://127.0.0.1:8765`. O mapa de fundo usa recursos da internet.
- **Encerramento:** fechar o monitor e parar os times e o servidor nos respectivos terminais. Para remover os dados gerados, usar `.\gradlew.bat clean` no Windows ou `./gradlew clean` no Ubuntu. Os botões dos monitores avulsos encerram apenas a visualização.

O servidor e os dois times usam a porta TCP `12300`. O monitor desktop usa o RMI em `1099`. São configurações de teste local com contas de exemplo. Executar uma partida por vez na mesma máquina e restringir o acesso externo a essas portas.

## Atualizar e resolver problemas de configuração

- **Atualização:** com a árvore de trabalho limpa, executar `git pull --ff-only` dentro do clone e repetir `classes` com o Wrapper do sistema.
- **JDK diferente do 21:** conferir `java -version` e `javac -version`. Se o Wrapper usar outro Java, ajustar `JAVA_HOME` para o JDK 21 no terminal usado para rodar o projeto.
- **Erro de certificado no primeiro download no Windows:** em uma rede que usa certificados instalados no Windows, configurar o Wrapper para consultar esse repositório de certificados e repetir o comando:

  ```powershell
  $env:JAVA_OPTS = '-Djavax.net.ssl.trustStoreType=Windows-ROOT -Djavax.net.ssl.trustStore=NONE'
  .\gradlew.bat classes
  ```

- **A partida não começa:** conferir se ambos os times foram iniciados a partir da raiz do mesmo clone. Aguardar as 32 autenticações antes do **Enter**. Se já houver outra execução usando `12300`, `1099` ou `8765`, encerrá-la antes de iniciar os componentes correspondentes.
