module Main (main) where

import Biblioteca
import Persistencia
import System.Environment (getArgs)
import System.FilePath ((</>))
import System.IO (hFlush, hSetEncoding, stdin, stdout, utf8)

main :: IO ()
main = do
  hSetEncoding stdin utf8
  hSetEncoding stdout utf8
  argumentos <- getArgs
  case argumentos of
    [] -> iniciar "dados"
    [pasta] -> iniciar pasta
    _ -> putStrLn "Uso: cabal run a19p4-biblioteca-interativa-exe -- [diretorio-dos-dados]"

iniciar :: FilePath -> IO ()
iniciar pasta = do
  resultado <- carregarBiblioteca pasta
  case resultado of
    Nothing -> do
      putStrLn "Não foi possível carregar a biblioteca."
      putStrLn "Verifique os arquivos livros.tsv, usuarios.tsv e reservas.tsv."
    Just biblioteca -> do
      putStrLn "Biblioteca universitária — sistema de consultas e reservas"
      menu (pasta </> "reservas.tsv") biblioteca

menu :: FilePath -> Biblioteca -> IO ()
menu arquivoReservas biblioteca = do
  putStrLn "\n=== Menu principal ==="
  putStrLn "1. Listar livros"
  putStrLn "2. Pesquisar livro por código"
  putStrLn "3. Pesquisar livros por título"
  putStrLn "4. Consultar usuário"
  putStrLn "5. Reservar livro"
  putStrLn "6. Listar reservas"
  putStrLn "0. Sair"
  putStr "Escolha uma opção: "
  hFlush stdout
  opcao <- getLine
  case opcao of
    "0" -> putStrLn "Até a próxima!"
    "1" -> do
      mostrarLivros biblioteca
      menu arquivoReservas biblioteca
    "2" -> do
      consultarLivro biblioteca
      menu arquivoReservas biblioteca
    "3" -> do
      consultarTitulo biblioteca
      menu arquivoReservas biblioteca
    "4" -> do
      consultarUsuario biblioteca
      menu arquivoReservas biblioteca
    "5" -> do
      atualizada <- executarReserva arquivoReservas biblioteca
      menu arquivoReservas atualizada
    "6" -> do
      listarReservas biblioteca
      menu arquivoReservas biblioteca
    _ -> do
      putStrLn "Opção inválida."
      menu arquivoReservas biblioteca

mostrarLivros :: Biblioteca -> IO ()
mostrarLivros biblioteca =
  case livros biblioteca of
    [] -> putStrLn "Nenhum livro cadastrado."
    acervo -> mapM_ (mostrarLivro biblioteca) acervo

mostrarLivro :: Biblioteca -> Livro -> IO ()
mostrarLivro biblioteca livro = do
  let situacao =
        case buscarReservaDoLivro (codigoLivro livro) (reservas biblioteca) of
          Nothing -> "disponível"
          Just _ -> "reservado"
  putStrLn
    ( show (codigoLivro livro) ++ " — " ++ titulo livro
        ++ " (" ++ autor livro ++ ", " ++ show (ano livro) ++ ")"
        ++ " [" ++ situacao ++ "]"
    )

consultarLivro :: Biblioteca -> IO ()
consultarLivro biblioteca = do
  codigo <- lerCodigo "Código do livro: "
  case codigo of
    Nothing -> putStrLn "Código inválido: informe um inteiro positivo."
    Just c ->
      case buscarLivro c (livros biblioteca) of
        Nothing -> putStrLn "Livro não encontrado."
        Just livro -> do
          mostrarLivro biblioteca livro
          case nomeDoReservante c biblioteca of
            Nothing -> pure ()
            Just nome -> putStrLn ("Reservado por: " ++ nome)

consultarTitulo :: Biblioteca -> IO ()
consultarTitulo biblioteca = do
  putStr "Trecho do título: "
  hFlush stdout
  termo <- getLine
  case pesquisarLivrosPorTitulo termo (livros biblioteca) of
    [] -> putStrLn "Nenhum livro encontrado."
    encontrados -> mapM_ (mostrarLivro biblioteca) encontrados

consultarUsuario :: Biblioteca -> IO ()
consultarUsuario biblioteca = do
  matricula <- lerCodigo "Matrícula: "
  case matricula of
    Nothing -> putStrLn "Matrícula inválida: informe um inteiro positivo."
    Just m ->
      case buscarUsuario m (usuarios biblioteca) of
        Nothing -> putStrLn "Usuário não encontrado."
        Just usuario ->
          putStrLn (show (matriculaUsuario usuario) ++ " — " ++ nomeUsuario usuario)

listarReservas :: Biblioteca -> IO ()
listarReservas biblioteca =
  case reservas biblioteca of
    [] -> putStrLn "Nenhuma reserva registrada."
    registros -> mapM_ mostrar registros
  where
    mostrar reserva = do
      let codigo = codigoReservado reserva
      let matricula = matriculaReservante reserva
      let nome =
            case nomeDoReservante codigo biblioteca of
              Nothing -> "(desconhecido)"
              Just n -> n
      putStrLn
        ("Livro " ++ show codigo ++ " / Matrícula " ++ show matricula
          ++ " / " ++ nome)

executarReserva :: FilePath -> Biblioteca -> IO Biblioteca
executarReserva arquivoReservas biblioteca = do
  codigo <- lerCodigo "Código do livro: "
  matricula <- lerCodigo "Matrícula do usuário: "
  case (codigo, matricula) of
    (Just c, Just m) ->
      case reservar c m biblioteca of
        Nothing -> do
          putStrLn "Reserva não realizada: livro/usuário inexistente ou livro indisponível."
          pure biblioteca
        Just atualizada -> do
          gravou <- salvarReservas arquivoReservas (reservas atualizada)
          if gravou
            then do
              putStrLn "Reserva realizada e salva no arquivo."
              pure atualizada
            else do
              putStrLn "Falha ao gravar o arquivo; a reserva não foi confirmada."
              pure biblioteca
    _ -> do
      putStrLn "Códigos inválidos: informe inteiros positivos."
      pure biblioteca

lerCodigo :: String -> IO (Maybe Int)
lerCodigo mensagem = do
  putStr mensagem
  hFlush stdout
  entrada <- getLine
  case reads entrada of
    [(n, "")] | n > 0 -> pure (Just n)
    _ -> pure Nothing
