import Data.List (unfoldr)

import Data.Monoid (Endo(..))

-- 练习 Wholemeal Programming

-- myFoldr
myFoldr :: Foldable t => (a -> b -> b) -> b -> t a -> b
myFoldr f base xs = appEndo (foldMap (\x -> Endo (\y -> f x y)) xs) base

-- 直接递归版本
fun1' :: [Integer] -> Integer
fun1' [] = 1
fun1' (x : xs)
    | even x = (x - 2) * fun1' xs
    | otherwise = fun1' xs

-- foldr / map / filter 版本
fun1 :: [Integer] -> Integer
fun1 = foldr (*) 1 . map (subtract 2) . filter even

fun2 :: Integer -> Integer
fun2 1 = 0
fun2 n = n + fun2 next
    where
        next = if even n then n `div` 2 else 3 * n + 1

-- iterate 版本
fun2' :: Integer -> Integer
fun2' = sum . takeWhile (> 1) . iterate nextStep
    where
        nextStep n = if even n then n `div` 2 else 3 * n + 1

-- unfoldr 版本
fun2'' :: Integer -> Integer
fun2'' = sum . unfoldr step
    where
        step 1 = Nothing
        step n = Just (n, if even n then n `div` 2 else 3 * n + 1)

data Tree a = Leaf
            | Node Integer (Tree a) a (Tree a)
    deriving (Show, Eq)

foldTree :: [a] -> Tree a
foldTree = foldr insert Leaf

makeNode :: a -> Tree a
makeNode x = Node 0 Leaf x Leaf

height :: Tree a -> Integer
height Leaf = -1
height (Node x _ _ _) = x

reBuild :: Tree a -> a -> Tree a -> Tree a
reBuild l root r = Node (max (height l) (height r) + 1) l root r

insert :: a -> Tree a -> Tree a
insert a Leaf = Node 0 Leaf a Leaf
insert a (Node _ left root right)
    | height left <= height right = reBuild (insert a left) root right
    | otherwise = reBuild left root (insert a right)

-- More folds

xor :: [Bool] -> Bool
xor = foldr (/=) False

map' :: (a -> b) -> [a] -> [b]
map' f l = foldr (\x y -> f x : y) [] l

myFoldl :: (a -> b -> a) -> a -> [b] -> a
myFoldl f base xs = foldr (\x packed y -> packed (f y x)) id xs base

-- f [1 2 3]

-- generate odd primes

sieveSundaram :: Integer -> [Integer]
sieveSundaram n = map (\x -> 2 * x + 1) remaining
    where
        remaining = filter (`notElem` removed) [1 .. n]
        removed = [i + j + 2 * i * j
                  | i <- [1 .. n], j <- [i .. n]
                  , i + j + 2 * i * j <= n]
