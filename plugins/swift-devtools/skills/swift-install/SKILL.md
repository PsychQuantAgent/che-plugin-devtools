---
name: swift-install
description: |
  用官方工具安裝、更新或切換 Swift：macOS 與 Linux 用 swiftly，Windows 用 winget；也安裝 Static Linux SDK，並讓它和 Swift 的版本相同。
  Use when: 「安裝 Swift」「裝 swift sdk」「切換 Swift 版本」「更新 Swift」「install Swift」「swiftly」「swift: command not found」，或編譯時說 SDK 和編譯器的版本不合。只裝 Xcode 不適用。
argument-hint: "[版本，例如 6.4.4；不寫就用最新的穩定版]"
allowed-tools: Read, Bash, AskUserQuestion, WebFetch, TaskCreate, TaskUpdate
---

# 安裝 Swift

只用 swift.org 的官方安裝方式，不從別處下載。

## 先分清楚三樣東西

| 名稱 | 是什麼 |
|---|---|
| Swift 工具鏈（toolchain） | 編譯器與 `swift` 命令。在一台電腦上寫 Swift 要有它 |
| swiftly | 官方的安裝程式。裝工具鏈、切換版本，用在 macOS 與 Linux |
| Swift SDK | 替**另一種系統**編譯時用的元件，例如在 Mac 上編 Linux 的執行檔。它不含編譯器，只裝它不能寫 Swift |

## 安裝前先問

安裝會改變使用者的電腦。除非使用者這一次就是要你安裝，**第 3、4 步動手前先問一次**；從別的 skill 轉來這裡時也一樣。問的時候講明：

- 裝哪一版，裝什麼（工具鏈約 1 到 2 GB，SDK 約數百 MB）
- 會不會改 shell 的啟動檔
- 之後 `swift` 會不會變成另一個版本

## 步驟

用 `TaskCreate` 建立下面的工作，一列一項；這個 session 沒有 `TaskCreate` 時，照順序逐項做並回報。

| # | 工作 | 跳過條件 |
|---|---|---|
| 1 | 看現在有什麼 | 不可跳過 |
| 2 | 決定版本 | 使用者已指定 |
| 3 | 安裝或切換工具鏈 | 需要的版本已經裝好 |
| 4 | 安裝 Static Linux SDK | 不用替 Linux 編譯 |
| 5 | 驗證 | 不可跳過 |

### 1. 看現在有什麼

```bash
uname -sm
[ "$(uname -s)" != Darwin ] || xcode-select -p      # 沒有印出路徑時，不要執行 /usr/bin/swift：它會跳出安裝視窗
which -a swift
ls ~/.swiftly/bin/swiftly ~/.local/share/swiftly/bin/swiftly 2>/dev/null   # macOS 與 Linux 的位置
```

有 swift 再跑 `swift --version` 與 `swift sdk list`，有 swiftly 再跑 `swiftly list`。

- macOS 上 `/usr/bin/swift` 來自 Xcode 或 Command Line Tools。**它不能搭配 Static Linux SDK**，那要用 swift.org 的工具鏈。只寫 Apple 平台的程式，它就夠了，不必再裝。
- `which -a` 列出兩個時，先列的先用。兩個可能印出同樣的版本號，要看路徑才分得出來。
- 每個工具鏈共用同一份 SDK 清單，所以 `swift sdk list` 列得出來，不代表版本和現在的 `swift` 相同。

### 2. 決定版本

沒有指定時用最新的穩定版。專案有 `.swift-version` 時照它；`Package.swift` 第一行的 `swift-tools-version` 是最低版本。

```bash
curl -fsSL --compressed https://www.swift.org/api/v1/install/releases.json | jq -r '.[-1] | .name + "  " + .date'
```

沒有 `jq` 時用 `swiftly list-available`，或看 <https://www.swift.org/install/>。

### 3. 安裝或切換工具鏈

**macOS 或 Linux，還沒有 swiftly**：打開官方頁面，照上面現在的指令做，不要用記憶裡的網址：

- macOS：<https://www.swift.org/install/macos/>
- Linux：<https://www.swift.org/install/linux/>。`swiftly init` 會列出還缺的系統套件與安裝指令；那些要 `sudo`，請使用者自己執行。

在**新的暫存目錄**裡做，不要在專案裡：`curl -O` 會把檔案留在目前的目錄，`swiftly init` 也可能在目前的 git 專案裡新增 `.swift-version`。

- `swiftly init` 會改 shell 的啟動檔，讓新開的終端機用它裝的 `swift`。使用者不想改時加 `--no-modify-profile`。
- `swiftly init` 會順便裝最新版。只要某一版時用 `swiftly init --skip-install`，再 `swiftly install <版本>`；第一個裝的自動成為預設。
- 裝完要讀 `env.sh` 才找得到 `swiftly`，用 bash 或 zsh 讀；Ubuntu 的 `sh` 會說 `Bad substitution`。
- Linux 上缺系統套件時，`swiftly install` 的結束碼是 1，但工具鏈可能已經裝好（實測如此）。看 `swiftly list`；把它列出的套件裝上之後，不必重裝。
- 它問的問題，讀不到回答時一律當成「好」。所以要先問過使用者，不要靠它自己的提示。

**已經有 swiftly**：

```bash
swiftly install 6.4.4                  # 安裝，不切換
swiftly run swift --version +6.4.4     # 只有這一次用這個版本，什麼都不改
swiftly use --global-default 6.4.4     # 改整台電腦的預設
swiftly use 6.4.4                      # 改這個專案：新增或修改 git 專案最上層的 .swift-version
```

- 只是要編一次別的版本時用第二行，不要切換。
- `swiftly install --use` 和最後一行一樣，會在 git 專案裡寫 `.swift-version`。
- **更新**：`swiftly install latest`，再照上面切換，舊版留著。不要用 `swiftly update`，它會移除舊版，而別的專案可能還需要。

**Windows**：照 <https://www.swift.org/install/windows/>。先裝 Visual Studio 的 C++ 元件與 Windows SDK，再裝 Swift：`winget install --id Swift.Toolchain -e --source winget`。開發人員模式也要開。程式只需要在 Linux 環境跑時，WSL 比較簡單：在 WSL 裡照 Linux 的做法。

### 4. 安裝 Static Linux SDK

**SDK 的版本要和工具鏈完全相同**，這是官方的要求。只差最後一碼時可能編得過（實測 6.4.4 的工具鏈配 6.4.1 的 SDK，小程式可以），但不要靠它。下面印出某一版的安裝指令，網址與檢查碼都來自 swift.org：

```bash
curl -fsSL --compressed https://www.swift.org/api/v1/install/releases.json | jq -r --arg v 6.4.4 '.[] | select(.name == $v) | .tag as $t | .platforms[] | select(.platform == "static-sdk") | "swift sdk install https://download.swift.org/\($t | ascii_downcase)/static-sdk/\($t)/\($t)_static-linux-\(.version).artifactbundle.tar.gz --checksum \(.checksum)"'
```

- 沒有印出東西：那一版沒有這個 SDK（6.0 才開始有），或版本寫法不同：有的寫 `6.3`，有的寫 `6.4.0`，以那份清單的 `name` 為準。沒有 `jq` 時，到安裝頁找 Static Linux SDK，按「Copy install command」。
- 用同一版的工具鏈執行印出來的指令，例如 `swiftly run swift sdk install … +6.4.4`。
- **已經有別版的 SDK 時**：官方建議先移除（`swift sdk remove <名稱>`），但別的專案可能在用，先問。兩版並存時，編譯要寫出 SDK 的全名，`swift-devtools:swift-linux-build` 就是這樣寫。
- `--checksum` 不可以拿掉。檢查碼不合時停下，不要改用別的來源。

### 5. 驗證

- [ ] `swiftly run swift --version +<版本>` 印出要的版本
- [ ] 裝了 SDK 時，`swift sdk list` 有 `swift-<版本>-RELEASE_static-linux-…`，版本和上一行相同
- [ ] 在暫存目錄 `swift package init --type executable --name hello`，`swiftly run swift run +<版本>` 印得出結果

回報：裝了什麼、哪一版，啟動檔改了沒有，怎麼切回去（`swiftly use --global-default <舊版本>`，或 `xcode`）。目前這個 shell 的 `swift` 是哪一個（`which swift`）和新開的終端機可能不同，分開寫，後者請使用者自己看。

## 移除

`swiftly uninstall <版本>` 移除工具鏈，`swift sdk remove <名稱>` 移除 SDK。別的專案可能還在用，先問。

## 接下來

- 在 Mac 上編 Linux 的執行檔：`swift-devtools:swift-linux-build`
- 程式在 Linux 上編不過：`swift-devtools:swift-linux-port`
