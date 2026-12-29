module ExprT where

data ExprT = Lit Integer
           | Add ExprT ExprT
           | Mul ExprT ExprT
  deriving (Show, Eq)

evel :: ExprT -> Integer
evel (Lit x) = x
evel (Add x y) = evel x + evel y
evel (Mul x y) = evel x * evel y

example = evel (Add (Lit 1)(Lit 23))