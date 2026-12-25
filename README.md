# Playground

个人学习与练习代码集合，按知识领域与语言分类。

## 目录结构

```text
.
├── FP/                          # 函数式编程
│   ├── Haskell/
│   │   ├── CIS194/              # CIS 194 课程练习
│   │   │   ├── lecture-1/       # 数字拆分、反转、信用卡校验
│   │   │   ├── lecture-2/       # 日志解析与二叉搜索树
│   │   │   ├── lecture-3/       # 列表练习：skips、localMaxima、histogram
│   │   │   └── lecture-4/       # 高阶函数与 Wholemeal Programming
│   │   ├── Linear_Structures/   # 线性数据结构（待补充）
│   │   └── .vscode/             # Haskell 工具链配置
│   └── Lean4/                   # Lean 4 练习（待补充）
├── OOP/                         # 面向对象编程
│   ├── CPP/                     # C++ 练习（待补充）
│   └── Python/                  # Python 练习（待补充）
├── Playground.code-workspace    # VS Code 多根工作区
├── LICENSE
└── .gitignore
```

## 说明

- `FP/Haskell/CIS194/lecture-2/logs/` 存放日志解析练习的测试数据。
- `FP/Haskell/.vscode/settings.json` 固定 Haskell 工具链版本（GHC 9.10.3、HLS 2.14.0.0）。
- 用 VS Code 打开 `Playground.code-workspace` 可一次加载所有子目录。
