# Atividade guiada 15.4 — Biblioteca interativa

**BCC111 — Programação Funcional · Capítulo 15: Valores em um contexto**  
**Repositório:** `a19.4-biblioteca-interativa` · **Pacote:** `a19p4-biblioteca-interativa`  
**Modalidade:** demonstração e refatoração conduzidas pelo professor, sem entrega avaliativa obrigatória.

## 1. Objetivo

Esta atividade parte de uma aplicação **completa e funcional**, escrita de
modo convencional, para tornar visível como as abstrações `Functor`,
`Applicative` e `Monad` melhoram a expressão da lógica de negócio.

A implementação inicial já permite consultar livros e usuários, pesquisar
títulos, criar reservas e persistir essas reservas em um arquivo de texto.
Durante a aula, a aplicação continuará funcionando enquanto algumas funções
forem refatoradas. O objetivo é **preservar o comportamento observável**,
e não reescrever a interface ou a infraestrutura.

Não é necessário criar instâncias de classes: usaremos as instâncias existentes
de `Maybe`. A sintaxe `do` aparece desde o início na interface `IO`;
a novidade da terceira etapa será usá-la na **lógica pura com `Maybe`**.

## 2. Executar o sistema

É necessário ter GHC, Cabal e Git instalados. A partir da raiz do projeto:

```bash
cabal update
cabal build --enable-tests
cabal run a19p4-biblioteca-interativa-exe
```

A aplicação procura os arquivos TSV no diretório `dados/`, relativo ao
**diretório atual**. Portanto, execute os comandos na raiz do repositório.

Também é possível indicar outro diretório de dados:

```bash
cabal run a19p4-biblioteca-interativa-exe -- dados
```

Para executar os testes e experimentar as funções:

```bash
cabal test --test-show-details=direct
cabal repl a19p4-biblioteca-interativa
```

A implementação da branch `main` já passa nos testes públicos.
Os mesmos testes são usados após cada etapa da refatoração.

### Exemplo de sessão

```text
Biblioteca universitária — sistema de consultas e reservas

=== Menu principal ===
1. Listar livros
2. Pesquisar livro por código
3. Pesquisar livros por título
4. Consultar usuário
5. Reservar livro
6. Listar reservas
0. Sair
Escolha uma opção: 5
Código do livro: 1
Matrícula do usuário: 1001
Reserva realizada e salva no arquivo.
```

Reinicie o programa e escolha a opção 6 para verificar que a reserva persiste
entre execuções. **Atenção:** essa operação altera `dados/reservas.tsv`.
Para recuperar os dados iniciais:

```bash
git restore dados/reservas.tsv
```

Use `git restore` somente se desejar descartar as reservas realizadas.

## 3. Organização do projeto

| Caminho | Responsabilidade |
|---|---|
| `src/Biblioteca.hs` | Tipos, buscas e regras de negócio puras; foco das refatorações |
| `src/Persistencia.hs` | Leitura, interpretação e escrita de arquivos TSV |
| `app/Main.hs` | Menu, entrada e saída, mensagens e estado em memória |
| `dados/` | Exemplos de livros, usuários e reservas |
| `test/MainSpec.hs` | Testes públicos Hspec que verificam o comportamento |
| `cabal.project` e `.cabal` | Configuração de compilação e testes |
| `.github/` | Workflow e grupos de autograding reutilizados pela disciplina |

Os dados são representados por:

```haskell
data Livro = Livro
  { codigoLivro :: Int
  , titulo :: String
  , autor :: String
  , ano :: Int
  } deriving (Eq, Show)

data Usuario = Usuario
  { matriculaUsuario :: Int
  , nomeUsuario :: String
  } deriving (Eq, Show)

data Reserva = Reserva
  { codigoReservado :: Int
  , matriculaReservante :: Int
  } deriving (Eq, Show)
```

Há uma lista de livros, uma lista de usuários e uma lista de reservas em
`Biblioteca`. Cada código de livro corresponde a **um exemplar**: não são
permitidas duas reservas para o mesmo código. Uma mesma pessoa pode reservar
livros distintos. O sistema não implementa cancelamentos.

### Formato dos arquivos

Os arquivos têm cabeçalhos e campos separados pelo caractere de tabulação
(TSV; não são valores separados por ponto e vírgula):

```text
livros.tsv:
codigo  titulo  autor  ano

usuarios.tsv:
matricula  nome

reservas.tsv:
codigoLivro  matriculaUsuario
```

O separador entre as colunas é TAB, não um espaço. Os arquivos fornecidos
contêm exemplos completos. A aplicação recusa arquivos com cabeçalhos,
identificadores ou referências inconsistentes.

O código de persistência retorna `Nothing` para erros de leitura/formato; a
aplicação ainda não apresenta as causas individualizadas. Essa limitação
poderá motivar um estudo posterior sobre `Either`.

## 4. Primeiro momento — Compreender a solução convencional

Antes de alterar o código, explore:

1. A declaração dos tipos algébricos e a recursão nas funções de busca.
2. As expressões `case` usadas para tratar `Just` e `Nothing`.
3. A separação entre funções puras e operações `IO`.
4. Como `menu` mantém o estado em memória e como `salvarReservas` o grava.
5. O funcionamento de `lerLivros`, `lerUsuarios` e `lerReservas`.

Localize os comentários `TODO (aula, etapa ...)` em `src/Biblioteca.hs`.
**Não altere** o módulo `Persistencia` nem o menu durante a refatoração.

## 5. Segundo momento — Refatorar com as abstrações

### Etapa 1: `Functor`

Refatore:

```haskell
tituloDoLivro :: Int -> [Livro] -> Maybe String
```

A transformação deve obter o título apenas quando a busca resultar em
`Just livro`. Empregue `fmap` ou `<$>` e remova o `case` repetitivo.

Experimente:

```haskell
tituloDoLivro 1 [Livro 1 "Exemplo" "Autor" 2020]
-- Just "Exemplo"

tituloDoLivro 99 [Livro 1 "Exemplo" "Autor" 2020]
-- Nothing
```

### Etapa 2: `Applicative`

Refatore:

```haskell
criarSolicitacao :: Int -> Int -> Biblioteca -> Maybe Solicitacao
```

Uma solicitação combina a busca de um livro e a busca de um usuário.
A escolha da segunda busca **não depende do resultado da primeira**.
Use `Solicitacao`, `<$>` e `<*>` no lugar dos dois `case` aninhados.

**Importante:** `criarSolicitacao` não verifica se o livro está disponível.
Ela apenas associa um livro existente a um usuário existente.

### Etapa 3: `Monad`

Refatore:

```haskell
nomeDoReservante :: Int -> Biblioteca -> Maybe String
reservar :: Int -> Int -> Biblioteca -> Maybe Biblioteca
```

Para descobrir quem reservou um livro, a matrícula necessária para a
segunda busca precisa ser obtida na primeira consulta. Compare a função
original com uma versão usando `>>=` ou notação `do`.

Na operação de reserva, mantenha esta ordem lógica:

1. Buscar o livro e o usuário;
2. Verificar a disponibilidade (`Maybe ()`);
3. Registrar a reserva de forma pura;
4. Devolver a biblioteca atualizada no contexto `Maybe`.

A persistência continua sendo feita pela interface **somente após o sucesso**
da operação. Por que `verificarDisponibilidade` retorna `Maybe ()`, e não um
`Bool` puro?

## 6. Critérios de comparação

Depois de cada refatoração:

```bash
cabal build --enable-tests
cabal test --test-show-details=direct
```

Os testes exercitam consultas, solicitações, regras de reserva e interpretação
dos arquivos. Observe, em especial, os casos `Nothing` e a preservação das
reservas já existentes.

Perguntas para debate:

- Que código repetitivo desaparece com `fmap`?
- Por que as duas buscas de `criarSolicitacao` podem ser combinadas com `<*>`?
- Em `nomeDoReservante`, como determinar a segunda consulta sem conhecer a
  primeira reserva encontrada?
- Qual a diferença entre ignorar o valor `()` de uma verificação bem-sucedida
  e ignorar o próprio resultado contextualizado?
- Por que a gravação dos arquivos continua em `IO`?

## 7. Autograding e GitHub

O repositório possui os mesmos arquivos de infraestrutura utilizados nas
outras atividades: `.github/workflows/classroom.yml` e
`.github/classroom/autograding.json`. Esses nomes são **históricos** e não
significam que GitHub Classroom esteja em uso.

O autograding está separado em quatro grupos de testes, com 10 pontos
**apenas como referência técnica**. Esta atividade é de resolução guiada e
**não estabelece, por si só, nota ou prazo de entrega**.

Caso o professor disponibilize um repositório individual para exploração:

```bash
git status
git add src/Biblioteca.hs
git commit -m "Refatora consultas da biblioteca"
git push origin main
```

Não publique a branch `solution` nem os materiais de referência do professor.
O gerenciador Python usado pela disciplina não foi incluído neste repositório;
a integração deve ser conferida antes de qualquer provisionamento automático.

## 8. Continuação possível

Em estudo dirigido posterior, pode ser útil substituir `Maybe` por
`Either ErroBiblioteca` nas operações de domínio, permitindo distinguir
falhas que hoje são representadas indistintamente por `Nothing`.
Essa extensão **não faz parte da implementação atual**.
