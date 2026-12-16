# 🔐 PokéGuard — Central de Segurança da Liga Pokémon

**Instituição:** Instituto Federal da Paraíba (IFPB)  
**Curso:** CST em Redes de Computadores  
**Disciplina:** Programação de Scripts  
**Linguagem:** Bash Script  
**Interface gráfica:** YAD  

---

## 📌 1. Sobre o Projeto

O PokéGuard é uma aplicação desenvolvida em Bash Script com interface gráfica construída utilizando YAD (Yet Another Dialog).

O projeto simula uma central de segurança da Liga Pokémon, cuja finalidade é auxiliar os treinadores na criação de senhas aleatórias e na identificação de possíveis senhas fracas.

A aplicação permite gerar senhas personalizadas, verificar sua presença em um dicionário de senhas comuns, identificar substituições de caracteres conhecidas como Leetspeak e atribuir insígnias conforme os critérios de segurança implementados.

O desenvolvimento segue o conceito de modularização, utilizando funções e o comando `source` para organizar e reutilizar o código.

---

## 🎯 2. Objetivos

- Desenvolver um gerador de senhas aleatórias.
- Permitir a configuração dos tipos de caracteres utilizados.
- Validar o tamanho e as quantidades mínimas das senhas.
- Identificar senhas fracas por meio de um arquivo de dicionário.
- Implementar normalização de caracteres (Leetspeak).
- Atribuir insígnias de segurança às senhas geradas.
- Desenvolver uma interface gráfica utilizando YAD.
- Aplicar modularização e reutilização de código em Bash.

---

## ⚙️ 3. Funcionalidades

### 3.1. Identidade do Treinador

Ao iniciar o sistema, o usuário informa seu nome ou apelido e escolhe seu Pokémon inicial favorito.

O sistema apresenta uma mensagem personalizada de boas-vindas.

### 3.2. Gerador de Senhas

Permite configurar a geração de senhas com:

- Tamanho entre 6 e 18 caracteres.
- Letras minúsculas.
- Letras maiúsculas.
- Números.
- Caracteres especiais.
- Quantidade mínima de caracteres de cada categoria selecionada.

O sistema gera três senhas aleatórias diferentes, respeitando as configurações informadas.

### 3.3. Auditoria de Senhas

As senhas geradas são verificadas localmente utilizando um arquivo de dicionário (wordlist).

O sistema identifica correspondências com palavras ou senhas comuns e apresenta alertas quando encontra possíveis senhas fracas.

A auditoria também considera substituições de caracteres conhecidas como Leetspeak.

### 3.4. Normalização Leetspeak

O sistema converte determinados números e símbolos em letras correspondentes para identificar variações de palavras comuns.

| Caractere | Substituição |
|-----------|--------------|
| 0 | o |
| 1 | i |
| 3 | e |
| 4 | a |
| 5 | s |
| 7 | t |
| @ | a |
| $ | s |
| ! | i |

Exemplo:

- `p4t0` → `pato`
- `p1k4chu` → `pikachu`
- `ch4rm4nd3r` → `charmander`
- `p0k3m0n` → `pokemon`

A comparação também desconsidera diferenças entre letras maiúsculas e minúsculas.

### 3.5. Sistema de Insígnias

O PokéGuard atribui insígnias conforme os critérios atendidos pelas senhas:

- 🪨 **Insígnia Rocha:** a senha respeita o tamanho mínimo configurado.
- 💧 **Insígnia Cascata:** utiliza pelo menos duas categorias de caracteres.
- ⚡ **Insígnia Trovão:** não foi encontrada no dicionário normalizado.
- 🌈 **Insígnia Arco-Íris:** atende aos critérios anteriores e às quantidades mínimas configuradas.

### 3.6. Classificação das Senhas

O sistema apresenta três classificações:

- **Senha reprovada:** apresenta correspondência com palavras fracas ou não atende aos critérios básicos.
- **Senha em observação:** atende a alguns critérios, mas não cumpre toda a política configurada.
- **Senha aprovada pela política local:** atende a todos os critérios implementados.

**Observação:** as insígnias e classificações possuem finalidade didática e não representam uma certificação real de segurança.

---

## 📁 4. Estrutura do Projeto

O projeto está organizado em módulos para facilitar a manutenção e a reutilização do código.

```text
pokeguard/
│
├── main.sh
│
├── lib/
│   ├── validacao.sh
│   ├── gerador.sh
│   ├── dicionario.sh
│   ├── insignias.sh
│   └── interface.sh
│
├── dados/
│   └── wordlist.txt
│
├── tests/
│   └── testes.sh
│
└── README.md
```

### Responsabilidade dos arquivos

**main.sh**
- Arquivo principal da aplicação.
- Importa os módulos utilizando `source`.
- Controla o fluxo de execução do programa.

**lib/validacao.sh**
- Valida o tamanho das senhas.
- Verifica as categorias selecionadas.
- Valida as quantidades mínimas.
- Verifica as dependências necessárias.

**lib/gerador.sh**
- Monta o conjunto de caracteres.
- Gera senhas aleatórias.
- Produz três senhas diferentes.

**lib/dicionario.sh**
- Carrega o arquivo de wordlist.
- Normaliza palavras e senhas.
- Identifica correspondências exatas.
- Verifica palavras fracas inseridas em senhas maiores.

**lib/insignias.sh**
- Avalia os critérios de segurança.
- Atribui as insígnias.
- Define a classificação das senhas.

**lib/interface.sh**
- Apresenta as janelas gráficas utilizando YAD.
- Exibe formulários, mensagens e resultados.
- Organiza a interação com o usuário.

**dados/wordlist.txt**
- Armazena palavras e senhas comuns utilizadas na auditoria.

**tests/testes.sh**
- Executa testes das funções de validação, geração e auditoria.

---

## 💻 5. Tecnologias Utilizadas

- **Bash:** linguagem utilizada no desenvolvimento da aplicação.
- **YAD:** ferramenta utilizada para construir as interfaces gráficas.
- **Linux:** ambiente de execução.
- **Coreutils:** ferramentas utilizadas para operações com caracteres e geração aleatória, incluindo `shuf`.
- **Grep:** utilizado em verificações e contagens de caracteres.

---

## 📦 6. Instalação das Dependências

Antes de executar o projeto, é necessário instalar o YAD e as ferramentas utilizadas.

Em distribuições baseadas em Debian ou Ubuntu, execute:

```bash
sudo apt update
sudo apt install yad coreutils grep gawk -y
```

---

## 🚀 7. Como Executar

Primeiramente, acesse a pasta do projeto:

```bash
cd pokeguard
```

Conceda permissão de execução aos scripts:

```bash
chmod +x main.sh
chmod +x tests/testes.sh
```

Inicie a aplicação:

```bash
./main.sh
```

O sistema apresentará a interface gráfica para identificação do treinador.

---

## 🧪 8. Execução dos Testes

O projeto possui um arquivo de testes automatizados para verificar o funcionamento das principais funções.

Para executar os testes, utilize:

```bash
./tests/testes.sh
```

Os testes verificam:

- Validação do tamanho das senhas.
- Validação das configurações.
- Rejeição de quantidades inválidas.
- Normalização Leetspeak.
- Identificação de palavras fracas.
- Geração de senhas com tamanho correto.
- Respeito às quantidades mínimas de caracteres.

---

## 📚 9. Arquivo de Dicionário (Wordlist)

O projeto utiliza um arquivo de texto localizado em:

```text
dados/wordlist.txt
```

Esse arquivo contém palavras e senhas comuns utilizadas para identificar possíveis vulnerabilidades nas senhas geradas.

A atividade sugere a seguinte wordlist como referência:

https://raw.githubusercontent.com/danieldonda/wordlist/refs/heads/master/TOP500.txt

Para baixar essa lista diretamente na pasta de dados, execute:

```bash
curl -L 'https://raw.githubusercontent.com/danieldonda/wordlist/refs/heads/master/TOP500.txt' -o dados/wordlist.txt
```

A verificação é realizada localmente, sem tentativas de autenticação em sites ou serviços externos.

---

## 🔒 10. Segurança e Limitações

O PokéGuard possui finalidade acadêmica e demonstra conceitos básicos de geração e auditoria de senhas.

Algumas considerações importantes:

- A auditoria depende das palavras existentes no arquivo de dicionário.
- Uma senha não encontrada na wordlist não é necessariamente segura.
- A normalização Leetspeak contempla apenas as substituições implementadas.
- A classificação representa somente os critérios definidos neste projeto.
- O sistema não substitui ferramentas profissionais de gerenciamento e avaliação de senhas.

---

## 👨‍💻 11. Considerações Finais

O desenvolvimento do PokéGuard proporciona a aplicação prática dos conhecimentos adquiridos na disciplina de Programação de Scripts, especialmente no uso de Bash, funções, modularização, validação de dados, manipulação de arquivos e construção de interfaces gráficas com YAD.

Além disso, o projeto demonstra a importância da utilização de senhas fortes e da implementação de mecanismos básicos de verificação para aumentar a segurança de sistemas.

**PokéGuard — Protegendo os treinadores contra a Equipe Rocket!** 🔐⚡

---
