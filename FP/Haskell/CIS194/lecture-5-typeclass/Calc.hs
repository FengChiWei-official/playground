module Calc where

import ExprT (ExprT(..))
import Parser (parseExp)
import Control.Monad.Except (ExceptT(ExceptT))
import StackVM (StackExp)

-- Exercise 1

evel :: ExprT -> Integer
evel (Lit x) = x
evel (Add x y) = evel x + evel y
evel (Mul x y) = evel x * evel y

example1 :: Integer
example1 = evel (Add (Lit 1)(Lit 23))

-- Exercise 2

evalString :: String -> Maybe Integer
evalString = fmap evel . parseExp Lit Add Mul 

example2 ::Maybe Integer
example2 = evalString "1+2*3*4"

example3 :: Maybe Integer
example3 = evalString "1*2+*4"

-- Exercise 3

class Expr a where

    lit' :: Integer -> a
    opA :: a -> a -> a
    opM :: a -> a -> a

instance Expr ExprT where

    lit' :: Integer -> ExprT
    lit' = Lit    
    opA :: ExprT -> ExprT -> ExprT
    opA = Add
    opM :: ExprT -> ExprT -> ExprT
    opM = Mul


-- 可以有参数类型

example4 :: Expr a => a
example4 = opM (lit' 233) (opA (lit' 2) (lit' 34))

-- 可以指派具体类型到参数
reify :: ExprT -> ExprT
reify = id

-- 错误的
-- reify' :: Expr a => a -> ExprT
-- reify' = id

-- 纠正版本

{-# LANGUAGE RankNTypes #-}

reify'' :: (forall a. Expr a => a) -> ExprT
reify'' x = x

example5 :: ExprT
example5 = reify example4
example6 :: ExprT
example6 = reify'' example4
-- Extent
-- 可以定义环了

-- class ExprRing a b where
--     lit'' :: a -> b
--     opA' :: b -> b -> b
--     opM' :: b -> b -> b
--     -- 结合和交换律？

-- class 的类型类约束中的每一个约束都要完整体现所要求的所有类型参数。
-- 按上面的错误定义， 调用 opA', 编译器会不知道使用哪一种ExprRing a ExprT的定义。

-- exercise 4

-- 其他class可以有相同的构造器， 但是是不同的语义。
-- 通过实现新的eval实现

newtype MinMax = MinMax Integer deriving (Eq, Show)
newtype Mod7 = Mod7 Integer deriving (Eq, Show)

instance Expr MinMax where
    lit' :: Integer -> MinMax
    lit' = MinMax
    opA :: MinMax -> MinMax -> MinMax
    opA (MinMax x) (MinMax y) = MinMax (max x y)
    opM :: MinMax -> MinMax -> MinMax
    opM (MinMax x) (MinMax y) = MinMax (min x y)

instance Expr Bool where
    lit' :: Integer -> Bool
    lit' = (> 0)
    opA :: Bool -> Bool -> Bool
    opA = (||)
    opM :: Bool -> Bool -> Bool
    opM = (&&)

testExp :: Expr a => Maybe a
testExp = parseExp lit' opA opM "(3 * -4) + 5"

testInteger :: Maybe ExprT
testInteger = testExp :: Maybe ExprT
testBool :: Maybe Bool

testBool = testExp :: Maybe Bool
testMM :: Maybe MinMax
testMM = testExp :: Maybe MinMax

-- Exercise 5 stack machine

-- pass

