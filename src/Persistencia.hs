module Persistencia
  ( carregarBiblioteca
  , salvarReservas
  , lerLivros
  , lerUsuarios
  , lerReservas
  , escreverReservas
  ) where

import Biblioteca
import Control.Exception (evaluate)
import Data.List (nub)
import System.FilePath ((</>))
import System.IO.Error (catchIOError)

-- Arquivos TSV com cabeçalhos e campos separados por tabulação.
-- Os erros de leitura/formato são representados por Nothing.
-- Em uma aula posterior, esse resultado poderá ser refinado com Either.

lerLivros :: String -> Maybe [Livro]
lerLivros = lerTabela "codigo\ttitulo\tautor\tano" lerLivro

lerUsuarios :: String -> Maybe [Usuario]
lerUsuarios = lerTabela "matricula\tnome" lerUsuario

lerReservas :: String -> Maybe [Reserva]
lerReservas = lerTabela "codigoLivro\tmatriculaUsuario" lerReserva

lerTabela :: String -> (String -> Maybe a) -> String -> Maybe [a]
lerTabela cabecalho analisar conteudo =
  case map (filter (/= '\r')) (lines conteudo) of
    h : linhas | h == cabecalho ->
      lerRegistros (filter (not . null) linhas)
    _ -> Nothing
  where
    lerRegistros [] = Just []
    lerRegistros (linha : resto) =
      case analisar linha of
        Nothing -> Nothing
        Just valor ->
          case lerRegistros resto of
            Nothing -> Nothing
            Just valores -> Just (valor : valores)

lerLivro :: String -> Maybe Livro
lerLivro linha =
  case separar '\t' linha of
    [codigo, nome, nomeAutor, anoPublicacao] ->
      case (inteiroPositivo codigo, inteiroPositivo anoPublicacao) of
        (Just c, Just a) | not (null nome) && not (null nomeAutor) ->
          Just (Livro c nome nomeAutor a)
        _ -> Nothing
    _ -> Nothing

lerUsuario :: String -> Maybe Usuario
lerUsuario linha =
  case separar '\t' linha of
    [matricula, nome] ->
      case inteiroPositivo matricula of
        Just m | not (null nome) -> Just (Usuario m nome)
        _ -> Nothing
    _ -> Nothing

lerReserva :: String -> Maybe Reserva
lerReserva linha =
  case separar '\t' linha of
    [codigo, matricula] ->
      case (inteiroPositivo codigo, inteiroPositivo matricula) of
        (Just c, Just m) -> Just (Reserva c m)
        _ -> Nothing
    _ -> Nothing

inteiroPositivo :: String -> Maybe Int
inteiroPositivo texto =
  case reads texto of
    [(n, "")] | n > 0 -> Just n
    _ -> Nothing

separar :: Char -> String -> [String]
separar separador texto =
  case break (== separador) texto of
    (campo, []) -> [campo]
    (campo, _ : resto) -> campo : separar separador resto

escreverReservas :: [Reserva] -> String
escreverReservas registros =
  unlines
    ( "codigoLivro\tmatriculaUsuario"
        : [ show (codigoReservado r) ++ "\t" ++ show (matriculaReservante r)
          | r <- registros
          ]
    )

carregarBiblioteca :: FilePath -> IO (Maybe Biblioteca)
carregarBiblioteca pasta = do
  textoLivros <- lerArquivoSeguro (pasta </> "livros.tsv")
  textoUsuarios <- lerArquivoSeguro (pasta </> "usuarios.tsv")
  textoReservas <- lerArquivoSeguro (pasta </> "reservas.tsv")
  pure $
    case (textoLivros, textoUsuarios, textoReservas) of
      (Just conteudoLivros, Just conteudoUsuarios, Just conteudoReservas) ->
        case
          ( lerLivros conteudoLivros
          , lerUsuarios conteudoUsuarios
          , lerReservas conteudoReservas
          ) of
          (Just ls, Just us, Just rs) ->
            let biblioteca = Biblioteca ls us rs
            in if dadosConsistentes biblioteca
                 then Just biblioteca
                 else Nothing
          _ -> Nothing
      _ -> Nothing

-- Impede IDs duplicados, reservas repetidas para o mesmo exemplar
-- e referências a livros/usuários que não existem nos outros arquivos.
dadosConsistentes :: Biblioteca -> Bool
dadosConsistentes biblioteca =
  idsUnicos (map codigoLivro ls)
    && idsUnicos (map matriculaUsuario us)
    && idsUnicos (map codigoReservado rs)
    && all reservaValida rs
  where
    ls = livros biblioteca
    us = usuarios biblioteca
    rs = reservas biblioteca

    idsUnicos xs = length xs == length (nub xs)

    reservaValida r =
      codigoReservado r `elem` map codigoLivro ls
        && matriculaReservante r `elem` map matriculaUsuario us

lerArquivoSeguro :: FilePath -> IO (Maybe String)
lerArquivoSeguro caminho =
  catchIOError
    (do
       texto <- readFile caminho
       _ <- evaluate (length texto)
       pure (Just texto))
    (\_ -> pure Nothing)

salvarReservas :: FilePath -> [Reserva] -> IO Bool
salvarReservas caminho registros =
  catchIOError
    (do
       writeFile caminho (escreverReservas registros)
       pure True)
    (\_ -> pure False)
