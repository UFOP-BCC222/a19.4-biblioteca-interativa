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

-- Etapa 1: uma transformação pura sobre um resultado Maybe.
tituloDoLivro :: Int -> [Livro] -> Maybe String
tituloDoLivro codigo acervo =
  titulo <$> buscarLivro codigo acervo

-- Etapa 2: duas consultas escolhidas independentemente e combinadas.
criarSolicitacao :: Int -> Int -> Biblioteca -> Maybe Solicitacao
criarSolicitacao codigo matricula biblioteca =
  Solicitacao
    <$> buscarLivro codigo (livros biblioteca)
    <*> buscarUsuario matricula (usuarios biblioteca)

-- Etapa 3: o usuário a consultar depende da reserva localizada.
nomeDoReservante :: Int -> Biblioteca -> Maybe String
nomeDoReservante codigo biblioteca = do
  reserva <- buscarReservaDoLivro codigo (reservas biblioteca)
  usuario <- buscarUsuario (matriculaReservante reserva) (usuarios biblioteca)
  pure (nomeUsuario usuario)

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

-- Etapa 3: a falha de qualquer passo interrompe o encadeamento.
reservar :: Int -> Int -> Biblioteca -> Maybe Biblioteca
reservar codigo matricula biblioteca = do
  livro <- buscarLivro codigo (livros biblioteca)
  usuario <- buscarUsuario matricula (usuarios biblioteca)
  verificarDisponibilidade livro biblioteca
  pure (registrarReserva livro usuario biblioteca)
