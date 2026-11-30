module Main (main) where

import Biblioteca
import Persistencia
import Test.Hspec

livro1, livro2, livro3 :: Livro
livro1 = Livro 1 "Dom Casmurro" "Machado de Assis" 1899
livro2 = Livro 2 "Vidas Secas" "Graciliano Ramos" 1938
livro3 = Livro 3 "O Cortiço" "Aluísio Azevedo" 1890

usuario1, usuario2 :: Usuario
usuario1 = Usuario 1001 "Ana Souza"
usuario2 = Usuario 1002 "Bruno Lima"

bibliotecaExemplo :: Biblioteca
bibliotecaExemplo =
  Biblioteca [livro1, livro2, livro3] [usuario1, usuario2] [Reserva 2 1002]

main :: IO ()
main = hspec $ do
  describe "consultas" $ do
    it "localiza um livro cadastrado" $
      buscarLivro 1 (livros bibliotecaExemplo) `shouldBe` Just livro1

    it "nao encontra codigo inexistente" $
      buscarLivro 99 (livros bibliotecaExemplo) `shouldBe` Nothing

    it "transforma o titulo preservando o contexto Maybe" $ do
      tituloDoLivro 1 (livros bibliotecaExemplo) `shouldBe` Just "Dom Casmurro"
      tituloDoLivro 99 (livros bibliotecaExemplo) `shouldBe` Nothing

    it "pesquisa trecho do titulo sem distinguir maiusculas" $
      pesquisarLivrosPorTitulo "VIDAS" (livros bibliotecaExemplo)
        `shouldBe` [livro2]

    it "localiza usuario pela matricula" $ do
      buscarUsuario 1001 (usuarios bibliotecaExemplo) `shouldBe` Just usuario1
      buscarUsuario 9999 (usuarios bibliotecaExemplo) `shouldBe` Nothing

  describe "solicitacoes" $ do
    it "combina livro e usuario cadastrados" $
      criarSolicitacao 1 1001 bibliotecaExemplo
        `shouldBe` Just (Solicitacao livro1 usuario1)

    it "propaga falha na busca de livro" $
      criarSolicitacao 99 1001 bibliotecaExemplo `shouldBe` Nothing

    it "propaga falha na busca de usuario" $
      criarSolicitacao 1 9999 bibliotecaExemplo `shouldBe` Nothing

  describe "reservas" $ do
    it "registra livro disponivel para usuario existente" $
      reservar 1 1001 bibliotecaExemplo
        `shouldBe`
          Just
            (bibliotecaExemplo { reservas = [Reserva 2 1002, Reserva 1 1001] })

    it "rejeita reserva de livro inexistente" $
      reservar 99 1001 bibliotecaExemplo `shouldBe` Nothing

    it "rejeita reserva de usuario inexistente" $
      reservar 1 9999 bibliotecaExemplo `shouldBe` Nothing

    it "impede duas reservas do mesmo exemplar" $
      reservar 2 1001 bibliotecaExemplo `shouldBe` Nothing

    it "preserva o estado original depois da atualizacao pura" $
      reservas bibliotecaExemplo `shouldBe` [Reserva 2 1002]

    it "encontra a pessoa que reservou um livro" $ do
      nomeDoReservante 2 bibliotecaExemplo `shouldBe` Just "Bruno Lima"
      nomeDoReservante 1 bibliotecaExemplo `shouldBe` Nothing

    it "verifica explicitamente a disponibilidade" $ do
      verificarDisponibilidade livro1 bibliotecaExemplo `shouldBe` Just ()
      verificarDisponibilidade livro2 bibliotecaExemplo `shouldBe` Nothing

  describe "arquivos TSV" $ do
    it "interpreta dados validos de livros" $
      lerLivros "codigo\ttitulo\tautor\tano\n1\tDom Casmurro\tMachado\t1899\n"
        `shouldBe` Just [Livro 1 "Dom Casmurro" "Machado" 1899]

    it "interpreta dados validos de usuarios" $
      lerUsuarios "matricula\tnome\n1001\tAna Souza\n"
        `shouldBe` Just [usuario1]

    it "rejeita cabecalho incorreto" $
      lerLivros "codigo\tnome\n1\tLivro\n" `shouldBe` Nothing

    it "rejeita registros com campos ou numeros invalidos" $ do
      lerLivros "codigo\ttitulo\tautor\tano\nX\tLivro\tAutor\t2020\n"
        `shouldBe` Nothing
      lerReservas "codigoLivro\tmatriculaUsuario\n1\tabc\n"
        `shouldBe` Nothing

    it "serializa reservas e permite a leitura de volta" $
      lerReservas (escreverReservas [Reserva 2 1002, Reserva 1 1001])
        `shouldBe` Just [Reserva 2 1002, Reserva 1 1001]
