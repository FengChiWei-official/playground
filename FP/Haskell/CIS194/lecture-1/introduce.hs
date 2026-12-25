int2Digit :: Integer -> [Integer]
int2Digit 0 = [0]
int2Digit x = go x []
    where
        go n acc
            | n <= 0 = acc
            | otherwise = go n' (dig : acc)
                where
                    n' = n `div` 10
                    dig = n `mod` 10

myReverse :: [a] -> [a]
myReverse [] = []
myReverse xs = go xs []
    where
        go :: [a] -> [a] -> [a]
        go [] acc = acc
        go (y : ys) acc = go ys (y : acc)

doubleOther :: [Integer] -> [Integer]
doubleOther xs = [if i `mod` 2 == 0 then v * 2 else v | (i, v) <- zip [1..] xs]

validateId :: [Integer] -> Bool
validateId digits = go digits 0 `mod` 10 == 0
    where
        go [] acc = acc
        go (val : rest) acc
            | val >= 10 = go rest (acc + val - 9)
            | otherwise = go rest (acc + val)

main :: IO Bool
main = (validateId . doubleOther . myReverse . int2Digit) <$> (readLn :: IO Integer)
