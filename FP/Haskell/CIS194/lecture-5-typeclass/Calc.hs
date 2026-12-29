
import ExprT (ExprT)


evel :: ExprT -> Integer
evel (Lit x) = x
evel (Add x y) = evel x + evel y
