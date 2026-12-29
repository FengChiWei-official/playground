module High where

import Data.List (unfoldr)
-- Practicing applying Wholemeal Programming

-- 原型
fun1' :: [Integer] -> Integer

fun1' [] = 1
fun1' (x:xs) 
    | even x = (x - 2) * fun1' xs
    | otherwise = fun1' xs

-- 改进
fun1 :: [Integer] -> Integer

fun1 = foldr (*) 1 . map ((-) 2) . filter even

-- point free:
-- fun1 x = foldr (*) 1 . map ((-) 2) . filter even $ x

-- 如果某个操作是无害的，那么超过原本的定义也可以接受(-)2


fun2 :: Integer -> Integer

fun2 1 = 0 -- 函数的不动点之类的？
fun2 n 
    | even n = n + fun2 (n `div` 2)
    | otherwise = fun2 (3 * n + 1)

-- 改进
fun2' :: Integer -> Integer

fun2' = sum . takeWhile (>1) . iterate nextStep
    where
        nextStep n = if even n then n `div` 2 else 3 * n + 1

-- 另一种
fun2'' :: Integer -> Integer

fun2'' = sum . unfoldr step
    where
        step 1 = Nothing
        step n = Just (n, if even n then n `div` 2 else 3 * n + 1)