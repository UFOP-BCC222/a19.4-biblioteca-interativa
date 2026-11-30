module Biblioteca
  ( Livro(..)
  , Usuario(..)
  , Reserva(..)
  , Solicitacao(..)
  , Biblioteca(..)
  , buscarLivro
  , buscarUsuario
  , buscarReservaDoLivro
  , pesquisarLivrosPorTitulo
  , tituloDoLivro
  , criarSolicitacao
  , nomeDoReservante
  , verificarDisponibilidade
  , registrarReserva
  , reservar
  ) where

import Data.Char (toLower)
import Data.List (isInfixOf)

-- Tipos do domínio: não precisamos de novas instâncias de classes.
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

data Solicitacao = Solicitacao
  { livroSolicitado :: Livro
  , usuarioSolicitante :: Usuario
  } deriving (Eq, Show)

data Biblioteca = Biblioteca
  { livros :: [Livro]
  , usuarios :: [Usuario]
  , reservas :: [Reserva]
  } deriving (Eq, Show)

buscarLivro :: Int -> [Livro] -> Maybe Livro
buscarLivro _ [] = Nothing
buscarLivro codigo (livro : resto)
  | codigoLivro livro == codigo = Just livro
  | otherwise = buscarLivro codigo resto

buscarUsuario :: Int -> [Usuario] -> Maybe Usuario
buscarUsuario _ [] = Nothing
buscarUsuario matricula (usuario : resto)
  | matriculaUsuario usuario == matricula = Just usuario
  | otherwise = buscarUsuario matricula resto

buscarReservaDoLivro :: Int -> [Reserva] -> Maybe Reserva
buscarReservaDoLivro _ [] = Nothing
buscarReservaDoLivro codigo (reserva : resto)
  | codigoReservado reserva == codigo = Just reserva
  | otherwise = buscarReservaDoLivro codigo resto

pesquisarLivrosPorTitulo :: String -> [Livro] -> [Livro]
pesquisarLivrosPorTitulo termo =
  filter (\livro -> normalizar termo `isInfixOf` normalizar (titulo livro))
  where
    normalizar = map toLower

-- TODO (aula, etapa 1): refatorar com (<$>) ou fmap.
tituloDoLivro :: Int -> [Livro] -> Maybe String
tituloDoLivro codigo acervo =
  case buscarLivro codigo acervo of
    Nothing -> Nothing
    Just livro -> Just (titulo livro)

-- TODO (aula, etapa 2): refatorar com (<$>) e (<*>).
-- As duas consultas são determinadas antes de se conhecerem os resultados.
criarSolicitacao :: Int -> Int -> Biblioteca -> Maybe Solicitacao
criarSolicitacao codigo matricula biblioteca =
  case buscarLivro codigo (livros biblioteca) of
    Nothing -> Nothing
    Just livro ->
      case buscarUsuario matricula (usuarios biblioteca) of
        Nothing -> Nothing
        Just usuario -> Just (Solicitacao livro usuario)

-- TODO (aula, etapa 3): refatorar com (>>=) ou do.
-- É preciso conhecer a matrícula registrada para consultar o usuário.
nomeDoReservante :: Int -> Biblioteca -> Maybe String
nomeDoReservante codigo biblioteca =
  case buscarReservaDoLivro codigo (reservas biblioteca) of
    Nothing -> Nothing
    Just reserva ->
      case buscarUsuario (matriculaReservante reserva) (usuarios biblioteca) of
        Nothing -> Nothing
        Just usuario -> Just (nomeUsuario usuario)

verificarDisponibilidade :: Livro -> Biblioteca -> Maybe ()
verificarDisponibilidade livro biblioteca =
  case buscarReservaDoLivro (codigoLivro livro) (reservas biblioteca) of
    Nothing -> Just ()
    Just _ -> Nothing

-- A atualização é pura: gravar a reserva em disco é responsabilidade da interface.
registrarReserva :: Livro -> Usuario -> Biblioteca -> Biblioteca
registrarReserva livro usuario biblioteca =
  biblioteca
    { reservas =
        reservas biblioteca
          ++ [Reserva (codigoLivro livro) (matriculaUsuario usuario)]
    }

-- TODO (aula, etapa 3): refatorar com notação do.
reservar :: Int -> Int -> Biblioteca -> Maybe Biblioteca
reservar codigo matricula biblioteca =
  case buscarLivro codigo (livros biblioteca) of
    Nothing -> Nothing
    Just livro ->
      case buscarUsuario matricula (usuarios biblioteca) of
        Nothing -> Nothing
        Just usuario ->
          case verificarDisponibilidade livro biblioteca of
            Nothing -> Nothing
            Just () -> Just (registrarReserva livro usuario biblioteca)
