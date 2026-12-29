-- CIS 194 Homework 2

module Log where

-- import Control.Applicative

newtype Severity = Severity Int
  deriving (Show, Eq)


-- 学习和类型的使用。
-- 这往往被其他语言实践忽略
data MessageType = Info
                 | Warning
                 | Error Severity
  deriving (Show, Eq)

newtype TimeStamp = TimeStamp Int
  deriving(Show, Eq)


-- 和类型， 类似Maybe
data LogMessage = LogMessage MessageType TimeStamp String
                | Unknown String
  deriving (Show, Eq)

-- 树一般都是把Leaf定义为一般意义上的null（节点的空指针域）
data MessageTree = Leaf
                 | Node MessageTree LogMessage MessageTree
  deriving (Show, Eq)

-- | @testParse p n f@ tests the log file parser @p@ by running it
--   on the first @n@ lines of file @f@.
testParse :: (String -> [LogMessage])
          -> Int -- lines to be prase
          -> FilePath 
          -> IO [LogMessage]
testParse parse n file = take n . parse <$> readFile file

-- | @testWhatWentWrong p w f@ tests the log file parser @p@ and
--   warning message extractor @w@ by running them on the log file
--   @f@.
testWhatWentWrong :: (String -> [LogMessage])
                  -> ([LogMessage] -> [String])
                  -> FilePath
                  -> IO [String]
testWhatWentWrong parse whatWentWrong file
  = whatWentWrong . parse <$> readFile file
