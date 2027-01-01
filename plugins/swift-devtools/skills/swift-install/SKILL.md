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
command -v swift && swift --version
command -v swiftly && swiftly list
command -v swift && swift sdk list
```

- macOS 上 `/usr/bin/swift` 是 Xcode 的。**它不能搭配 Static Linux SDK**，那要用 swift.org 的工具鏈。只寫 Apple 平台的程式，Xcode 的就夠了，不必再裝。
- 每個工具鏈共用同一份 SDK 清單，所以 `swift sdk list` 列得出來，不代表版本和現在的 `swift` 相同。

### 2. 決定版本

沒有指定時用最新的穩定版。專案有 `.swift-version` 時照它；`Package.swift` 第一行的 `swift-tools-version` 是最低版本。

```bash
curl -fsSL --compressed https://www.swift.org/api/v1/install/releases.json | jq -r '.[-1] | .name + "  " + .date'
```

### 3. 安裝或切換工具鏈

**安裝會改變使用者的電腦，下載約 1 到 2 GB。** 使用者沒有明說要裝時，先說要裝什麼、裝在哪裡，問一次。

**macOS 或 Linux，還沒有 swiftly**：打開官方頁面，照上面現在的指令做，不要用記憶裡的網址：

- macOS：<https://www.swift.org/install/macos/>
- Linux：<https://www.swift.org/install/linux/>。`swiftly init` 會列出還缺的系統套件與安裝指令；那些要 `sudo`，請使用者自己執行。

`swiftly init` 會改 shell 的啟動檔，讓 `swift` 換成它裝的那一個。使用者不想改時加 `--no-modify-profile`。

**已經有 swiftly**：

```bash
swiftly install 6.4.4          # 安裝，不切換
swiftly use 6.4.4              # 切換；目錄裡有 .swift-version 時改的是那個檔
swiftly run swift --version +6.4.4   # 只有這一次用這個版本
```

只是要編一次別的版本時，用最後一行，不要切換使用者的預設版本。

**Windows**：照 <https://www.swift.org/install/windows/>。先裝 Visual Studio 的 C++ 元件與 Windows SDK，再裝 Swift：`winget install --id Swift.Toolchain -e --source winget`。開發人員模式也要開。程式只需要在 Linux 環境跑時，WSL 比較簡單：在 WSL 裡照 Linux 的做法。

### 4. 安裝 Static Linux SDK

**SDK 的版本要和工具鏈完全相同**，這是官方的要求。只差最後一碼時可能編得過（實測 6.4.4 的工具鏈配 6.4.1 的 SDK，小程式可以），但不要靠它。下面印出某一版的安裝指令，網址與檢查碼都來自 swift.org：

```bash
curl -fsSL --compressed https://www.swift.org/api/v1/install/releases.json | jq -r --arg v 6.4.4 '.[] | select(.name == $v) | .tag as $t | .platforms[] | select(.platform == "static-sdk") | "swift sdk install https://download.swift.org/\($t | ascii_downcase)/static-sdk/\($t)/\($t)_static-linux-\(.version).artifactbundle.tar.gz --checksum \(.checksum)"'
```

- 沒有印出東西：那一版沒有這個 SDK（6.0 才開始有），或版本寫法不同（`6.2` 不寫成 `6.2.0`）。
- 用同一版的工具鏈執行印出來的指令，例如 `swiftly run swift sdk install … +6.4.4`。
- `--checksum` 不可以拿掉。檢查碼不合時停下，不要改用別的來源。

### 5. 驗證

- [ ] `swift --version`（或 `swiftly run swift --version +<版本>`）印出要的版本
- [ ] 裝了 SDK 時，`swift sdk list` 有 `swift-<版本>-RELEASE_static-linux-…`，版本和上一行相同
- [ ] 在暫存目錄 `swift package init --type executable --name hello`，`swift run` 印得出結果

回報：裝了什麼、哪一版、`swift` 現在指到哪一個、怎麼切回去（`swiftly use <舊版本>` 或 `swiftly use xcode`）。

## 移除

`swiftly uninstall <版本>` 移除工具鏈，`swift sdk remove <名稱>` 移除 SDK。別的專案可能還在用，先問。

## 接下來

- 在 Mac 上編 Linux 的執行檔：`swift-devtools:swift-linux-build`
- 程式在 Linux 上編不過：`swift-devtools:swift-linux-port`
