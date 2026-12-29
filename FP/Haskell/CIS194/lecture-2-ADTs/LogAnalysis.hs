{-# OPTIONS_GHC -Wall #-}
module LogAnalysis where

import Log
import Data.Maybe (mapMaybe)


parseMessage :: String -> LogMessage
parseMessage [] = Unknown "Null Message!"
parseMessage s = case words s of
  ("I":ts:rest) -> LogMessage Info (TimeStamp (read ts)) (unwords rest)
  ("W":ts:rest) -> LogMessage Warning (TimeStamp (read ts)) (unwords rest)
  ("E":level:ts:rest) ->
    LogMessage (Error (Severity (read level))) (TimeStamp (read ts)) (unwords rest)
  _ -> Unknown s

parse :: String -> [LogMessage]
parse = map parseMessage . lines

insert :: LogMessage -> MessageTree -> MessageTree
insert (Unknown _) tree = tree
insert m Leaf = Node Leaf m Leaf
insert m@(LogMessage _ (TimeStamp ts) _)
       (Node l m'@(LogMessage _ (TimeStamp ts') _) r)
    | ts <= ts' = Node (insert m l) m' r
    | otherwise = Node l m' (insert m r)
insert _ node = node

build :: [LogMessage] -> MessageTree
build = foldr insert Leaf

inOrder :: MessageTree -> [LogMessage]
inOrder Leaf = []
inOrder (Node l m r) = inOrder l ++ [m] ++ inOrder r

whatWentWrong :: [LogMessage] -> [String]
whatWentWrong = mapMaybe severeInfo . inOrder . build
    where
        severeInfo (LogMessage (Error (Severity lv)) _ info)
            | lv >= 50 = Just info
        severeInfo _ = Nothing
