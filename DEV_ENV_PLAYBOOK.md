# 开发环境整备 Playbook（跨设备复用）

> 基于 2026-12-29 对 EndeavourOS/Hyprland 工作站的整备实践整理。
> 目标：任意新设备按本清单执行后，得到一致的编译/LSP/VS Code/清理终态。
> 设备相关项（用户名、JDK 版本、rustup 路径、CPU/磁盘）需按实际情况替换；命令默认用户为 `${USER}`。

## 0. 终态清单

| 项 | 目标 |
|---|---|
| 系统包 | `clang`（含 `/usr/bin/clangd`）、`shellcheck`、`tectonic`、`typst`；不装系统 `nodejs`/`ghc`/`gopls`/`ruff`/`biome`/`jupyterlab`/完整 `texlive` |
| Node | nvm 管理，Node 24 为 default；旧 16/18 卸载；固定入口 `~/.local/share/node-bin` |
| Biome | `npm install -g @biomejs/biome`，经 `node-bin` 暴露 |
| Lean 4 | elan + `stable` 工具链；`lean`/`lake` 可用 |
| Haskell | GHCup 现有 GHC/HLS；`ghc`/`cabal`/`haskell-language-server-wrapper` 进 PATH |
| Go | `go install golang.org/x/tools/gopls@latest` → `~/go/bin/gopls` |
| Rust | rustup stable 且**必须** `rustup component add rust-analyzer` |
| Python | `uv tool install ruff`、`uv tool install --with ipykernel jupyterlab`；用户级 kernel `uv-python3`；`~/.local/bin/jupyter` 可用 |
| PATH | bash/fish/图形会话（`.profile`）三处一致，能直接调用全部语言工具 |
| VS Code | 5 个 profile：Default/Systems/App/FP/OJ，扩展矩阵精确匹配，OJ 只有 UI 层 |
| 文档处理 | `tectonic` + `typst` CLI；Default/Systems/App/FP 装 `james-yu.latex-workshop`、`bierner.markdown-mermaid`、`myriad-dreamin.tinymist`；OJ 不装 |
| LSP | clangd、HLS（无 importLens 报错）、Lean、rust-analyzer、gopls、Biome、JDT LS、tsserver、ruff、Pyright 可启动 |
| 磁盘 | 回收站清空；pip/uv/yay/JetBrains/cpptools/ghcup/cabal/nuget/pnpm/go 缓存与旧 JDK 清理 |

实机验证版本参考：clangd 23.1.7、shellcheck 0.12.0、Node 24.24.0、biome 2.6.12、Lean 4.37.1、gopls 0.25.0、ruff 0.17.8、HLS 2.14.0.0 (GHC 9.10.3)、rust-analyzer 1.98.1、tectonic 0.17.0、typst 0.15.1、markdown-mermaid 1.32.1、latex-workshop 10.21.1、tinymist 0.15.14。

各 profile 最终扩展数（含 UI 层）：Default 20、Systems 28、App 42（含 Jupyter pack 自动带入的 4 个包）、FP 30、OJ 5。

## 1. 核心原则

1. **安装来源优先级：语言级工具链/包管理器 > 系统包。**
   - ghcup / rustup / nvm / elan / `go install` / `uv tool` / `npm -g` / `cabal` 优先。
   - 仅语言生态没有对应管理器时用 `yay`（clang/clangd、shellcheck 等）。
   - 同一语言不同时装系统版与语言版（如系统 `nodejs` 与 nvm Node 并存会遮蔽路径）。
2. **一处定义 PATH，三处同步**：fish conf、bashrc、`~/.profile`。图形会话启动的 VS Code 只读 `.profile`/显示管理器环境，不能只改交互 shell。
3. **VS Code profile 之间不继承、不同步**：Default 的扩展集与设置就是“基础层”，一次性逐字写入 Default/Systems/App/FP；OJ 仅 UI 层。
4. **验证必须覆盖真实路径**：`command -v` 只证明有 shim，必须实际执行 `--version` 或启动 LSP 进程。
5. **CLI 安装/卸载不要用 `>/dev/null 2>&1 || true` 掩盖错误**，失败必须重试并保留输出；VS Code 市场偶发 TLS 断开，重试通常即成功。

## 2. 开始前：退出、备份

```bash
# 1) 退出所有 VS Code / JetBrains / 占用缓存的进程
pgrep -af '/usr/share/code/code|jetbrains|idea|pycharm|goland|webstorm' || true

# 2) 备份将被改写的配置
mkdir -p /tmp/dev-env-backup
cp -a ~/.config/Code/User/settings.json ~/.config/Code/User/globalStorage/storage.json /tmp/dev-env-backup/
cp -a ~/.config/Code/User/profiles /tmp/dev-env-backup/
cp -a ~/.profile ~/.config/bashrc/00-init ~/.config/fish/conf.d/00_init.fish /tmp/dev-env-backup/
```

全部验证通过后再删除 `/tmp/dev-env-backup`。

## 3. 系统包（Arch）

```bash
yay -S --needed clang shellcheck tectonic typst
```

- `clang` 同时提供 `/usr/bin/clang` 与 `/usr/bin/clangd`（`clangd --version` 核对）。
- `tectonic` 为自包含 XeTeX/TeXLive 引擎；`typst` 为 Typst CLI；两者 Arch 官方 extra 包即可，无需完整 texlive。
- sudo 需要密码时在 PTY 中交互输入，不要无密码假设。
- 不安装 `nodejs`、`ghc`、`gopls`、`ruff`、`biome`、`jupyterlab` 的系统包。

## 4. 语言工具链

### 4.1 nvm + Node 24 + Biome

```bash
export NVM_DIR="$HOME/.nvm"
. "$NVM_DIR/nvm.sh"
nvm install 24
nvm alias default 24.24.0        # 用精确版本；nvm alias default 24 可能提示 Version '24' does not exist
nvm use 24.24.0
mkdir -p "$HOME/.local/share"
ln -sfn "$HOME/.nvm/versions/node/v24.24.0/bin" "$HOME/.local/share/node-bin"
npm install -g @biomejs/biome
nvm uninstall 16.20.2 || true
nvm uninstall 18.20.8 || true
```

- `node-bin` 固定符号链接给 fish 和 GUI VS Code 用；nvm 命令本身只在 bash 中可用。
- 升级 Node 小版本后需重设该符号链接。

### 4.2 Lean 4（elan）

```bash
curl -fsSL https://raw.githubusercontent.com/leanprover/elan/master/elan-init.sh -o /tmp/elan-init.sh
sh /tmp/elan-init.sh -y --no-modify-path --default-toolchain stable
rm -f /tmp/elan-init.sh
```

网络慢时下载可能超过 300s；不要并发运行多个 elan 命令（会卡在 `.lock`）。若中断：
```bash
pkill -f 'elan|lean --version' || true
rm -f ~/.elan/toolchains/*.lock ~/.elan/tmp/*
~/.elan/bin/elan toolchain install stable
```
验证：`~/.elan/bin/lean --version`、`~/.elan/bin/lake --version`。

### 4.3 Go / gopls

```bash
go install golang.org/x/tools/gopls@latest
~/go/bin/gopls version
```

### 4.4 Rust / rust-analyzer

```bash
rustup component list --installed | grep rust-analyzer || rustup component add rust-analyzer
rust-analyzer --version
```

**关键坑**：Arch 的 `rustup` shim（如 `/usr/lib/rustup/bin/rust-analyzer`）存在不代表组件已装；缺组件时只会报 `error: Unknown binary 'rust-analyzer' in official toolchain`。VS Code 的 `rust-analyzer.server.path` 指向的必须是可执行成功的那条路径。

### 4.5 Python：ruff + JupyterLab（uv tool）

```bash
uv tool install ruff
uv tool install --with ipykernel jupyterlab
~/.local/share/uv/tools/jupyterlab/bin/python -m ipykernel install --user --name uv-python3 --display-name "Python 3 (uv)"
# uv tool 只暴露 jupyter-lab*，不创建 ~/.local/bin/jupyter；需要手工补链接
ln -sfn ~/.local/share/uv/tools/jupyterlab/bin/jupyter ~/.local/bin/jupyter
```

验证：`ruff --version`、`jupyter kernelspec list | grep uv-python3`。

## 5. PATH（fish / bash / 图形会话）

`~/.config/fish/conf.d/00_init.fish`：
```fish
fish_add_path /usr/lib/ccache/bin $HOME/.local/bin $HOME/.cargo/bin $HOME/.ghcup/bin $HOME/.cabal/bin $HOME/.elan/bin $HOME/.local/share/node-bin $HOME/go/bin
```
- 删除旧的逐行 `set -U fish_user_paths`。
- fish 不要 source `~/.ghcup/env`（POSIX 语法不支持），直接加 `$HOME/.ghcup/bin`。

`~/.config/bashrc/00-init` 末尾追加：
```bash
[ -f "$HOME/.ghcup/env" ] && . "$HOME/.ghcup/env"
export PATH="$HOME/.cabal/bin:$HOME/.elan/bin:$HOME/.local/share/node-bin:$HOME/go/bin:$PATH"
```

`~/.profile` 在 ghcup 行前追加（供显示管理器/GUI 程序继承）：
```bash
export PATH="$HOME/.local/bin:$HOME/.cargo/bin:$HOME/.cabal/bin:$HOME/.elan/bin:$HOME/.local/share/node-bin:$HOME/go/bin:$PATH"
```

验证（必须新进程）：
```bash
bash -lic 'for c in ghc cabal haskell-language-server-wrapper elan lean clangd node npm biome gopls rust-analyzer ruff jupyter shellcheck java; do command -v "$c" >/dev/null || echo "missing $c"; done; node -v; clangd --version | head -1; rust-analyzer --version'
fish -lic 'for c in ghc cabal haskell-language-server-wrapper elan lean clangd node npm biome gopls rust-analyzer ruff jupyter shellcheck java; command -v $c >/dev/null; or echo "missing $c"; end; node -v'
```
注意：`bash -lic` 会真正加载 rc；非登录 bash tool 环境可能没有新 PATH，GUI 冒烟测试若从旧环境启动 VS Code，应显式 export 新 PATH 后再启动。

## 6. VS Code profile / 扩展矩阵

### 6.1 重命名 + 工作区关联（VS Code 退出后改 storage.json）

- `~/.config/Code/User/globalStorage/storage.json`：只改 `userDataProfiles[].name`（location 不变），并合并 `.profileAssociations.workspaces`。
- 映射原则：OJ=`WS_Algorithm`；Systems=`algo`/`HomeworkRepo`；FP=`Playground*`；App=Python/ML/agent/TS/Rust 项目（如 `makabaka`、`LLM4Rail`、`RAG`）；Default=笔记/文档类（`Diary`、`obsidian/*`、`miaroKnowledge`、`career-analysis`）。
- 注意：`userDataProfiles` 里还可能有内置 `Agents`（builtin/agents），不要误删。
- 用 jq 合并后立刻 `jq '{profiles: ..., workspaces: ...}'` 核对。

### 6.2 图层与目标矩阵

**UI 层（所有 profile）**：
`akamud.vscode-theme-onedark`, `janw4ld.lambda-black`, `entuent.fira-code-nerd-font`, `katsute.code-background`, `asvetliakov.vscode-neovim`

**基础层（Default = UI + 以下；同步安装到 Systems/App/FP）**：
`davidanson.vscode-markdownlint`, `streetsidesoftware.code-spell-checker`, `mechatroner.rainbow-csv`, `redhat.vscode-yaml`, `tamasfe.even-better-toml`, `myriad-dreamin.tinymist`, `timonwong.shellcheck`, `docker.docker`, `ms-vscode-remote.remote-ssh`, `ms-vscode-remote.remote-ssh-edit`, `ms-vscode.remote-explorer`, `ms-vscode-remote.remote-containers`, `ms-vscode.remote-server`

**文档层（随基础层安装到 Default/Systems/App/FP，OJ 不装）**：
`bierner.markdown-mermaid`（Markdown 预览 Mermaid 图表；数学公式用内置 KaTeX `markdown.math.enabled`）、`james-yu.latex-workshop`（TeX 编译/预览，使用 `tectonic` 配方）。Typst 由已有 `myriad-dreamin.tinymist` 提供预览/LSP，系统 `typst` CLI 负责命令行渲染。不新建 Docs profile：笔记/文档分散在 Default（Diary/obsidian/miaroKnowledge/career-analysis）、Systems（HomeworkRepo 内的课程报告 .tex）与 App（makabaka 的 151 个 md），放入基础层才能在各工作区直接使用；OJ 仍保持零文档扩展。

**场景追加**：

| Profile | 追加扩展 |
|---|---|
| Default | 无 |
| OJ | 无（仅 UI 层，零 LSP/CMake/Python/Docker） |
| Systems | `llvm-vs-code-extensions.vscode-clangd`, `ms-vscode.cmake-tools`, `twxs.cmake`, `webfreak.debug`, `13xforever.language-x86-64-assembly`, `rust-lang.rust-analyzer`, `haskell.haskell`, `haskell.language-haskell` |
| App | `ms-python.python`, `ms-python.vscode-pylance`, `ms-python.debugpy`, `ms-python.vscode-python-envs`, `charliermarsh.ruff`, `ms-toolsai.jupyter`, `golang.go`, `biomejs.biome`, `dbaeumer.vscode-eslint`, `esbenp.prettier-vscode`, `mtxr.sqltools`, `mtxr.sqltools-driver-sqlite/pg/mysql`, `rust-lang.rust-analyzer`, `redhat.java`, `vscjava.vscode-java-debug/test` |
| FP | `haskell.haskell`, `haskell.language-haskell`, `leanprover.lean4`, `llvm-vs-code-extensions.vscode-clangd`, `ms-vscode.cmake-tools`, `twxs.cmake`, Python 四件套（`python/pylance/debugpy/python-envs`） |

**明确移除（所有 profile）**：`vscodevim.vim`（与 vscode-neovim 冲突）、`mitaki28.vscode-clang`、`ms-vscode.cpptools*`、`ms-vscode.cpp-devtools`、`vscjava.migrate-java-to-azure`、`ms-kubernetes-tools.vscode-kubernetes-tools`、`ms-azuretools.vscode-docker`、`ms-azuretools.vscode-containers`。

### 6.3 收敛命令与坑

```bash
# 每次只针对一个 profile；Default 不带 --profile
code --profile Systems --list-extensions | sort
code --profile Systems --uninstall-extension <id>   # 不要吞掉错误
code --profile Systems --install-extension <id>
```

**重要经验（实际踩过）**：
1. **不带 `--profile` 的 `code --uninstall-extension` 会影响全局/其他 profile**：卸载 Default 的 `ms-vscode.cmake-tools` 曾令 Systems/FP 也丢失 cmake-tools。收敛流程应为：先记录每个 profile 当前列表 → 逐 profile 卸载多余项 → 逐 profile 安装缺失项 → 全部完成后再跑一次全矩阵 diff，发现缺失立即补装。
2. **`code --install-extension` 会自动安装 `extensionPack` 依赖**：
   - `ms-toolsai.jupyter` 自动装 `ms-toolsai.jupyter-keymap/jupyter-renderers/vscode-jupyter-cell-tags/vscode-jupyter-slideshow`（App 视为允许的附属包）。
   - `leanprover.lean4` 自动装 `tombi-toml.tombi`（不在目标矩阵，需 `code --profile FP --uninstall-extension tombi-toml.tombi` 移除）。
3. **市场偶发失败**：曾失败 `webfreak.debug`、`haskell.haskell`、`mtxr.sqltools-driver-pg`、`vscjava.vscode-java-test`、`timonwong.shellcheck`、`leanprover.lean4`（`Client network socket disconnected before secure TLS connection was established`）。逐个重试即可成功；不要静默跳过。
4. **profile 目录旧版本清理**：
   - `.obsolete` 中列出的目录确认不被 `extensions.json` 引用后删除，再写回 `{}`。
   - `.vscode/extensions/extensions.json` 不要手改。
   - 旧版本双目录（`katsute.code-background-6.1.1`、`mechatroner.rainbow-csv-3.24.1`、`ms-vscode-remote.remote-ssh-0.124.0`）按计划 rm；profile manifest 里可能仍残留重复条目，VS Code 会按当前有效版本运行，CLI 列表按 id 去重。
   - 建议脚本化 diff：
     ```bash
     for pair in "Default|$DEF" "OJ|$OJ" "Systems|$SYS" "App|$APP" "FP|$FP"; do
       label="${pair%%|*}"; tgt="${pair#*|}"
       cur=$( [ "$label" = Default ] && code --list-extensions || code --profile "$label" --list-extensions )
       echo "== $label missing: $(comm -23 <(echo $tgt | tr ' ' '\n' | sort -u) <(echo "$cur" | sort))"
       echo "== $label extra:   $(comm -13 <(echo $tgt | tr ' ' '\n' | sort -u) <(echo "$cur" | sort))"
     done
     ```
5. **CPP 场景零 LSP 的 OJ**：扩展必须恰好 5 个 UI 扩展；F6 绑定在 `~/.config/Code/User/profiles/<OJ-location>/keybindings.json` 与 `tasks.json`。

## 7. VS Code 设置

基础设置写入 Default/Systems/App/FP 的 `settings.json`（FP `editor.fontSize` 为 16，其余 14），关键项：
- 主题 Atom One Dark、JetBrainsMono Nerd Font、行号 relative、`settingsSync.ignoredSettings: ["editor.fontSize"]`
- Copilot 全局关闭、`extensions.experimental.affinity: {"asvetliakov.vscode-neovim": 1}`
- vscode-neovim：`ctrlKeysForNormalMode/InsertMode: ["f","a"]`、`compositeKeys.jj = vscode-neovim.escape`、`sendRequestsToNeovim: true`
- `redhat.telemetry.enabled: false`、`git.autofetch: true`、`git.openRepositoryInParentFolders: "always"`、`docker.extension.enableComposeLanguageServer: false`
- watcher/search exclude `.git/objects`、`node_modules`、`.venv`
- 文档渲染（Default/Systems/App/FP）：`"markdown.math.enabled": true`；LaTeX Workshop 仅保留单一 `tectonic` 工具与配方：
  ```json
  "latex-workshop.latex.tools": [
    { "name": "tectonic", "command": "tectonic", "args": ["-X", "compile", "--synctex", "%DOC%.tex"], "env": {} }
  ],
  "latex-workshop.latex.recipes": [{ "name": "tectonic", "tools": ["tectonic"] }],
  "latex-workshop.latex.recipe.default": "first",
  "latex-workshop.latex.autoBuild.run": "onSave",
  "latex-workshop.latex.autoBuild.cleanAndRetry.enabled": false,
  "latex-workshop.latex.autoClean.run": "never",
  "latex-workshop.latex.build.forceRecipeUsage": true,
  "latex-workshop.view.pdf.viewer": "tab"
  ```
  注意 LaTeX Workshop 的 `%DOC%` 不含扩展名，Tectonic 必须写 `%DOC%.tex`；`cleanAndRetry.enabled: false` 避免失败重试时调用未安装的 `latexmk`。`forceRecipeUsage: true` 保证 `% !TEX program = xelatex` 等 magic comment 不会寻找未安装的 xelatex，统一走 tectonic（XeTeX 内核）。

场景专属：
- Systems：`clangd.path=/usr/bin/clangd`、`clangd.arguments=["--background-index","--clang-tidy"]`、`clangd.fallbackFlags=["-std=c++20","-Wall"]`、CMake Ninja + `CMAKE_EXPORT_COMPILE_COMMANDS=ON`、`rust-analyzer.server.path` 指向可用二进制、HLS GHCup 路径、关闭 importLens 三个开关。
- FP：HLS 同上 + Lean/clangd/CMake + Python basic 类型检查；`haskell.plugin.importLens.{codeActionsOn,codeLensOn,inlayHintsOn}=false`。
- App：Python basic、`go.toolsManagement.autoUpdate=false`、rust-analyzer path、`java.jdt.ls.java.home` 与 `java.configuration.runtimes` 按本机 JDK 版本替换。
- OJ：见原计划最小设置（无 minimap/breadcrumbs/quickSuggestions、autoSave onFocusChange、F6 默认 C++ build task、C 任务非默认）。

**HLS 经验**：
- `importLens` provider 报错的根因是隐式 cradle 下插件报错；关闭其 codeActions/codeLens/inlayHints 后消除。
- 不要顺手关闭 `explicit-fields.inlayHintsOn`：会导致 inlayHint 请求变成 `No plugins are available to handle this SMethod_TextDocumentInlayHint request`。保底只关 importLens。
- 首次打开文件仍可能看到两条瞬时报错（`explicit-fields: CollectRecords`、`foldingRange: GetCodeRange`），属加载竞态；HLS 版本日志出现 `haskell-language-server version: 2.14.0.0` 且后续无持续报错即可。
- `haskell.language-haskell` 由 `haskell.haskell` 的 extensionPack 自动带入，不必纠结其来源。

**Workspace Trust 经验**：
- `llvm-vs-code-extensions.vscode-clangd` 声明 `capabilities.untrustedWorkspaces.supported=false`，未受信任工作区（如 `/tmp`）中不会激活、无 clangd 进程。
- 自动化冒烟用 `code --disable-workspace-trust ...`；真实仓库首次打开需在 VS Code 弹窗点“信任”，否则 clangd 不启动。
- 已有窗口运行时，`code --new-window` 可能继承最后活动 profile（窗口标题会带旧 profile 名）；验证 Default 应先关闭全部 VS Code 再 `code --new-window`，或在 CLI 中显式指定目标 profile。

## 8. Playground 工作区

- `.vscode/extensions.json` 推荐：`haskell.haskell`, `leanprover.lean4`, `llvm-vs-code-extensions.vscode-clangd`, `ms-vscode.cmake-tools`, `ms-python.python`。
- `.vscode/settings.json` 在 `cSpell.words` 基础上追加 clangd/CMake/Python 项目级设置；`Playground.code-workspace` 保留 4 个根目录（Haskell/Lean4/CPP/Python）。

## 8.1 文档处理（Markdown / TeX / Typst）

**范围决策**：不新建 Docs profile；文档能力随基础层进入 Default/Systems/App/FP，OJ 不装。理由：原有 `tinymist`/`markdownlint`/`cspell` 已在基础层；笔记映射 Default，课程 TeX 在 Systems（HomeworkRepo），项目文档在 App（makabaka 151 个 md）。新增 profile 无继承，需重复 UI/基础设置且现有工作区无法直接复用。

```bash
# 系统编译器（Arch extra）
yay -S --needed tectonic typst

# VS Code 扩展（Default 与 --profile Systems/App/FP 各执行一次；OJ 跳过）
code --install-extension bierner.markdown-mermaid
code --install-extension james-yu.latex-workshop
```

验证：
```bash
# Markdown：内置预览 (Ctrl+Shift+V) + markdown-mermaid；数学公式由 markdown.math.enabled 开启
# 预览打开后 exthost.log 应出现 vscode.markdown-math、vscode.mermaid-markdown-features、bierner.markdown-mermaid 激活
# TeX：tectonic 直接编译或 LaTeX Workshop ctrl+alt+b / 保存自动构建
mkdir -p /tmp/doc-smoke && cd /tmp/doc-smoke
printf '\\documentclass{article}\n\\usepackage{amsmath}\n\\begin{document}\nHello $E=mc^2$\n\\end{document}\n' > test.tex
tectonic -X compile --synctex test.tex && ls test.pdf test.synctex.gz
# 中文 TeX 也可用 ctexart（首次会下载 bundle 包）
printf '\\documentclass{ctexart}\n\\begin{document}\n中文测试 $E=mc^2$\n\\end{document}\n' > test-zh.tex
tectonic -X compile test-zh.tex && ls test-zh.pdf
# Typst：CLI 与 VS Code Tinymist（LSP/预览）
printf '= Typst\n$ E = m c^2 $\n' > test.typ
typst compile test.typ test-typst.pdf && ls test-typst.pdf
# VS Code 冒烟：Default 不加 --profile，关闭全部窗口后启动
code --disable-workspace-trust --new-window /tmp/doc-smoke/test.tex
pgrep -af 'latex-workshop|tinymist' || true
# 打开 .typ 后应有 tinymist lsp 进程；聚焦窗口发送 Ctrl+K V 打开预览（标题带 (Preview)）
# 打开 .tex 后发送 Ctrl+Alt+B 触发 LaTeX Workshop 构建，应生成同目录 test.pdf + test.synctex.gz
```

补充：
- Tinymist 使用内置编译器做预览/LSP（预览日志 `compilation succeeded`、`preview server listening on http://127.0.0.1:<port>`）；`typst` CLI 供命令行 `compile/watch` 与导出，不配置自动导出以免每次保存生成 PDF。
- Tectonic v2 首次会下载 bundle 到 `~/.cache/tectonic`（小写；旧版 v1 缓存目录 `~/.cache/Tectonic` 可能并存，不要误删或混淆）；本次实测英文首次约 99s、中文 `ctex` 约 39s，之后可离线/快速编译，仅需离线时可加 `-C/--only-cached`。
- 中文 TeX 需要系统 CJK 字体（本机已有 Noto CJK / LXGW WenKai），`ctexart` 可正常生成 PDF。
- 不需要也不安装完整 `texlive` 元包（`texlive-latex` 仅下载就约 1.4GB）。

## 9. 深度磁盘清理

```bash
gio trash --empty                                   # 不可恢复，确认后执行
python3 -m pip cache purge
uv cache clean
rm -rf "$HOME/.cache/yay"/* "$HOME/.cache/JetBrains"/* "$HOME/.cache/vscode-cpptools" \
       "$HOME/.ghcup/cache"/* "$HOME/.cabal/packages" "$HOME/.nuget/packages" \
       "$HOME/.local/share/pnpm/store"
go clean -cache && go clean -modcache
rm -rf "$HOME/.jdks/corretto-1.8.0_442" "$HOME/.jdks/.corretto-1.8.0_442.intellij" \
       "$HOME/.jdks/jbr_dcevm-11.0.16" "$HOME/.jdks/.jbr_dcevm-11.0.16.intellij"
npm cache clean --force
```

经验：
- `~/.cache/pip` 可能残留小目录（如 `selfcheck`），可按需 `rm -rf ~/.cache/pip/selfcheck`。
- `uv cache clean` 应在工具安装完成后再执行；会清掉刚下载的安装缓存但不影响已安装工具。
- HLS/ghcup 实际运行时可能重新生成几百 KB 级 `~/.ghcup/cache`，清理后如再启动过 HLS 可收尾再清一次。
- 保留：`~/.ghcup/ghc`、`~/.ghcup/hls`、`~/.cabal/store`、`~/.local/share/JetBrains`、`~/.local/share/uv`、`~/go/bin`。
- 本次实测可用空间 110G → 217G（+107G）。

## 10. 验证脚本（按场景）

```bash
# 1) C++ clangd 静态检查
mkdir -p /tmp/lsp-smoke-cpp
printf 'int main(){return 0;}\n' > /tmp/lsp-smoke-cpp/main.cpp
printf 'cmake_minimum_required(VERSION 3.20)\nproject(smoke CXX)\nadd_executable(smoke main.cpp)\n' > /tmp/lsp-smoke-cpp/CMakeLists.txt
cmake -S /tmp/lsp-smoke-cpp -B /tmp/lsp-smoke-cpp/build -G Ninja -DCMAKE_EXPORT_COMPILE_COMMANDS=ON
clangd --compile-commands-dir=/tmp/lsp-smoke-cpp/build --check=/tmp/lsp-smoke-cpp/main.cpp 2>&1 | tee /tmp/clangd-check.log
grep -q 'All checks completed, 0 errors' /tmp/clangd-check.log

# 2) Lean
printf '#check Nat.add_comm\n' > /tmp/Test.lean
lean /tmp/Test.lean

# 3) OJ 编译运行命令
mkdir -p /tmp/oj
printf '#include <iostream>\nint main(){int a,b;std::cin>>a>>b;std::cout<<a+b<<"\\n";}\n' > /tmp/oj/test.cpp
(cd /tmp/oj && printf '1 2\n' | bash -c "g++ -std=c++20 -O2 -Wall -Wextra -pedantic 'test.cpp' -o 'test.out' && ./test.out")

# 4) 扩展矩阵
code --list-extensions | sort
code --profile OJ --list-extensions | sort
# OJ 必须恰好等于：akamud.vscode-theme-onedark asvetliakov.vscode-neovim entuent.fira-code-nerd-font janw4ld.lambda-black katsute.code-background
```

**LSP 冒烟方法**：
- 启动：`code --disable-workspace-trust --new-window --profile <P> <路径>`（Default 不加 `--profile`，先关闭全部窗口）
- 打开具体文件：`code --profile <P> --reuse-window <文件路径>`，稍后 `code --status` 确认窗口标题与 profile。
- 进程断言：`pgrep -af 'clangd|haskell-language-server|rust-analyzer|gopls|jdt.ls|tsserver|biome|lean --server|tinymist lsp'`
- 日志断言：`~/.config/Code/logs/<时间>/window*/exthost/exthost.log`、`exthost/output_logging_*/*`。
- 注意 `code --disable-workspace-trust` 是进程级参数：只有首个主进程带该参数，后续新窗口才继承。
- 文档扩展验收见 8.1：Markdown 预览激活 `vscode.markdown-math`/`vscode.mermaid-markdown-features`/`bierner.markdown-mermaid`；TeX `Ctrl+Alt+B` 生成 PDF+synctex；Typst `Ctrl+K V` 打开 `(Preview)` 且日志 `preview server listening`。

**OJ F6 自动化（Hyprland 0.57 Lua API）**：
```bash
# 聚焦标题包含 test.cpp 的 VS Code 窗口
hyprctl dispatch 'hl.dsp.focus({ window = hl.get_windows({ title = "test.cpp - OJ - Visual Studio Code" })[1] })'
# 发送 F6
hyprctl dispatch 'hl.dsp.send_shortcut({ mods = "", key = "F6" })'
# 依次输入 1 space 2 Return 给运行中的任务
for k in 1 space 2 Return; do hyprctl dispatch "hl.dsp.send_shortcut({ mods = \"\", key = \"$k\" })"; done
```

**收尾**：
```bash
rm -rf /tmp/lsp-smoke-cpp /tmp/lsp-smoke /tmp/oj /tmp/doc-smoke /tmp/Test.lean /tmp/clangd-check.log /tmp/dev-env-backup /tmp/code-*.log
pkill -TERM -f '/usr/share/code/code' || true
gio list trash:// | wc -l      # 预期 0
df -h /
```

## 11. 换设备时需替换的设备相关项

1. `~/.profile` / fish / bash 中的 `$HOME` 自动适配，但 GHCup 路径（`/home/<user>/.ghcup/bin/ghcup`）在 VS Code settings 中写死的需改。
2. Rust 的 `rust-analyzer` 路径：先 `command -v rust-analyzer` 并执行 `--version` 验证；`rust-analyzer.server.path` 填实际可执行路径（如系统 rustup 是 `/usr/lib/rustup/bin/rust-analyzer`，rustup 独立安装则是 `~/.cargo/bin/rust-analyzer`）。
3. JDK 路径（`/usr/lib/jvm/java-XX-openjdk`）随设备发行版与版本调整；App 的 `java.configuration.runtimes` 同步修改。
4. 旧 JDK 清理目录名以本机 `~/.jdks` 实际列表为准。
5. 终端/输入自动化工具（Hyprland `hyprctl` vs X11 `xdotool` vs `wtype`）按设备替换；仅用于验证，不进入配置依赖。
6. 系统包管理器非 Arch 时，用发行版对应包安装 `clang`/`shellcheck`/`tectonic`/`typst`（或发行版提供的 clangd/shellcheck/tectonic/typst），其余语言工具链步骤不变。
7. 中文 TeX（`ctexart`）要求系统安装 CJK 字体（如 `noto-fonts-cjk`、`otf-lxgw-wenkai` 等）；换设备先 `fc-list :lang=zh` 确认，不需要安装 `texlive-langchinese`。
8. Tectonic 缓存目录在用户 `$HOME`（v2 为 `~/.cache/tectonic`），若设备网络无法访问默认 bundle 镜像，首次编译会较慢或失败；可改用本机已有 TeX 发行版并调整 LaTeX Workshop recipe，或预先下载 bundle。
9. VS Code `settings.json` 中的 `json.schemaDownload.trustedDomains` 等由扩展自动追加，合并设置时保留而非覆盖；`DEV_ENV_PLAYBOOK` 中的 profile 计数以本机最终验收 diff 为准。

## 12. 失败/异常速查

| 现象 | 原因 | 处理 |
|---|---|---|
| `nvm alias default 24` 报 `Version '24' does not exist` | nvm alias 解析问题 | 用精确版本 `nvm alias default 24.24.0` |
| `lean --version` 卡在 `waiting for previous installation request ... lock` | 并发/中断遗留锁 | 杀残留 elan/lean 进程，删 `.lock` 与 `.elan/tmp/*` 后重跑 `elan toolchain install stable` |
| `rust-analyzer --version` 报 `Unknown binary` | rustup toolchain 缺组件 | `rustup component add rust-analyzer` |
| 某个 VS Code profile 扩展莫名缺失 | 之前在别的 profile 卸载时全局影响 | 全矩阵 diff 后对缺失 profile 重新 `--install-extension` |
| OJ/FP 多出 `ms-azuretools.vscode-containers` / `tombi-toml.tombi` | 残留全局目录 / extensionPack 自动带入 | 逐 profile `--uninstall-extension` 并复核 |
| clangd 已装但无进程 | 工作区未受信任（Restricted Mode） | 信任工作区或测试时 `--disable-workspace-trust` |
| HLS `provider FAILED: importLens` | 隐式 cradle 下 importLens 插件报错 | 关闭 `haskell.plugin.importLens.{codeActionsOn,codeLensOn,inlayHintsOn}` |
| HLS `No plugins are available ... inlayHint` | 同时关闭 explicit-fields 与 importLens 的 inlayHint | 保留 explicit-fields 开启，只关 importLens |
| `code --new-window` 打开成上次 profile | VS Code 新窗口默认继承最后 profile | 先关闭全部窗口再验证 Default，或显式传 `--profile` |
| uv 工具装完没有 `jupyter` 命令 | uv 只暴露 `jupyter-lab*` | 手工 symlink `~/.local/bin/jupyter` |
| LaTeX Workshop 构建报 `failed to open input file "test"` / `primary input not available` | `%DOC%` 不含扩展名，Tectonic 不会自动补 `.tex` | recipe args 改为 `["-X","compile","--synctex","%DOC%.tex"]` |
| LaTeX Workshop 构建失败后报 `spawn latexmk ENOENT` | 失败自动清理/重试默认调用 `latexmk` | 设置 `latex-workshop.latex.autoBuild.cleanAndRetry.enabled: false`、`autoClean.run: "never"` |
| 含 `% !TEX program = xelatex` 的旧文档在无 xelatex 机器编译失败/找错工具 | magic comment 覆盖 recipe | 设置 `latex-workshop.latex.build.forceRecipeUsage: true`，统一走 Tectonic |
| Tectonic 首次编译极慢、刷 `downloading ...` 或偶发 fetch 超时 | 首次下载 bundle 到 `~/.cache/tectonic`，网络/代理慢 | 耐心等或增大 timeout；重试会续用已缓存文件（本次英文 ~99s、中文 ctex ~39s）；仅离线用 `-C/--only-cached` |
| Typst 只开文件没有预览 | Tinymist 需显式触发预览命令 | `Ctrl+K V`（或命令面板 Typst Preview）；确认 `tinymist lsp` 进程与预览日志 `preview server listening` |
| Markdown 预览无 mermaid 图 | 当前 profile 未装 `bierner.markdown-mermaid` 或旧预览未刷新 | 给 Default/Systems/App/FP 安装该扩展并重新打开预览（`Ctrl+Shift+V`） |
| `code --profile Default` 行为异常/找不到 profile | Default 是隐式 profile，无 profile 目录条目 | 验证 Default 用不带 `--profile` 的 `code --new-window`，并先关闭全部已有窗口 |
