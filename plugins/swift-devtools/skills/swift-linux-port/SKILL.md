---
name: swift-linux-port
description: |
  讓只能在 macOS 編譯的 Swift package 也能在 Linux 編譯與執行：找出 CryptoKit、Darwin、AppKit 這類 Linux 沒有的東西，改成兩邊都能用，並在 Linux 上實際測試。
  Use when: 「讓這個 Swift 程式支援 Linux」「port to Linux」「no such module 'CryptoKit'」「no such module 'Darwin'」「在 Linux 編不過」。程式已經支援、只要產出執行檔時用 swift-linux-build。
argument-hint: "[package 的路徑]"
allowed-tools: Read, Write, Edit, Bash, Grep, Glob, AskUserQuestion, TaskCreate, TaskUpdate
---

# 讓 Swift package 支援 Linux

## 先判斷值不值得做

主程式靠 AppKit、SwiftUI、EventKit、ApplicationServices 這類框架才有意義時（視窗、行事曆、輔助使用權限），整個程式移不過去。回報這一點就停下；能移的只有不碰那些框架的部分，要不要拆出來由使用者決定。

## 步驟

用 `TaskCreate` 建立下面的工作，一列一項；這個 session 沒有 `TaskCreate` 時，照順序逐項做並回報。

| # | 工作 | 類型 |
|---|---|---|
| 1 | 找出 Linux 沒有的東西 | 機械 |
| 2 | **⚠️ 逐一決定怎麼改** | **判斷** |
| 3 | 修改，差異集中在一個檔 | 判斷 |
| 4 | macOS 上測試全過 | 驗證 |
| 5 | Linux 上編譯與測試 | 驗證 |

### 1. 找出 Linux 沒有的東西

先在 macOS 上 `swift build` 與 `swift test` 各一次，當作改動前的基準，**並讀警告**。

```bash
swift package describe --type json | jq -r '.targets[] | .name + "  " + .path'
grep -rnE '^[[:space:]]*(@preconcurrency )?import ' Sources Tests Package.swift | sed 's/.*import //' | sort | uniq -c
grep -rnE 'Darwin\.|os\(macOS\)|canImport|_np\(|st_[amc]timespec|autoreleasepool|DispatchSource\.makeFileSystem' Sources Tests
```

第一行看 target：名稱和 `Sources/` 底下的目錄大小寫要完全一致，也不能有兩個只差大小寫的 target（例如 `NoteBox` 與 `notebox`）。在 Mac 上它們是同一個目錄，編得過；在 Linux 上不是。

後兩行只是找位置。有結果的檔要打開讀那一段，再決定怎麼改；沒有列出來的差異由編譯器在第 5 步指出。

### 2. 逐一決定怎麼改

| 在 macOS 上用的 | 在 Linux 上 |
|---|---|
| `import CryptoKit` | 加 [swift-crypto](https://github.com/apple/swift-crypto)（寫法見下），`#if canImport(CryptoKit)` 用前者、否則 `import Crypto`，API 相同。只用到 SHA-256 而不想多一個相依套件時，可以自己寫一份，用標準的測試向量比對 |
| `import Darwin`，或寫死前綴的 `Darwin.read(…)` | 檔案已經 `import Foundation` 時，寫 `Foundation.read(…)`，macOS、glibc、musl 三種都能編。不 import Foundation 時用下面的寫法 |
| `stat` 的 `st_mtimespec`、`st_ctimespec` | `st_mtim`、`st_ctim` |
| `renamex_np(…, RENAME_EXCL)`（不蓋掉既有的檔） | `link` 之後 `unlink`。磁碟要支援 hard link，不支援時 `link` 會失敗，要照實回報。**不要改成先檢查再 `rename`**：中間別的程式可能建立那個檔 |
| `URLSession`、`URLRequest` | 多一行 `#if canImport(FoundationNetworking)` / `import FoundationNetworking` / `#endif` |
| `autoreleasepool { }` | 沒有。Linux 上直接執行內容 |
| `os.Logger`、`OSLog` | 沒有。用 [swift-log](https://github.com/apple/swift-log)，或寫到標準錯誤。debug 等級在 macOS 上平常看不到，所以在 Linux 上預設也不要印 |
| Keychain、`Security`、TCC 權限 | 沒有對應的。問使用者 Linux 上要怎麼做，不自己決定把密碼改存成檔案 |
| `Process` 執行 `/usr/bin/…`、`codesign`、`defaults`、`open` | 路徑或工具不同。用 `/usr/bin/env` 找，或標明這個功能只有 macOS 有 |
| 路徑 `~/Library/…` | 依 XDG：`$XDG_DATA_HOME`、`$XDG_CONFIG_HOME`、`$XDG_CACHE_HOME` |

只有 Linux 才用的相依套件，在 target 裡加條件：

```swift
.target(name: "NoteBox", dependencies: [
    .product(name: "Crypto", package: "swift-crypto", condition: .when(platforms: [.linux])),
])
```

版本範圍要讓專案宣告的最低版本（`swift-tools-version`）也編得過：新版的套件可能要求更新的 Swift。有 `Package.resolved` 時，用最低版本的工具鏈產生它。

直接 import C 函式庫時，**musl 也要寫**。Static Linux SDK 用的是 musl，只寫 `os(Linux)` 加 `Glibc` 會編不過：

```swift
#if canImport(Darwin)
import Darwin
#elseif canImport(Glibc)
import Glibc
#elseif canImport(Musl)
import Musl
#endif
```

行為也可能不同而編得過。這幾點要讀程式才看得到，逐一確認：

- **含 CRLF 的文字**：`text.components(separatedBy: "\n")` 在 macOS 切得開，在 Linux 整段不切；`text.range(of: "\n")` 則是 macOS 找不到、Linux 找得到（Swift 6.4.1 實測）。要在兩邊相同，改用 `text.unicodeScalars.split(separator: "\n", omittingEmptySubsequences: false).map(String.init)`。讀使用者的檔案時特別要查：`grep -rn 'separatedBy: "\\n"' Sources`。

- 檔名的大小寫：macOS 預設不分，Linux 分。靠不分大小寫才找得到檔的程式會失敗。是程式還是檔名寫錯，要看使用者已經有的檔案：先找完全相同的名稱，找不到才接受大小寫不同的，並告訴使用者。
- 檔名的 Unicode 形式：macOS 可能交還分解的形式（e 加重音），例如經過 `URL(fileURLWithPath:)` 之後；Linux 照存的位元組。比較檔名前，兩邊都先轉成同一種（`precomposedStringWithCanonicalMapping`）。使用者的資料檔裡若記著檔名，同一份檔在兩個系統上都要試。
- **時區**：精簡的 Linux（容器常見）沒有時區資料。這時 `TZ` 或 `/etc/localtime` 又指定了時區，靜態編譯的執行檔一用 `DateFormatter` 就會當掉（結束碼 133；Swift 6.4.1 實測）。改用 `TimeZone.secondsFromGMT(for:)` 加 `Calendar(identifier: .gregorian)` 的 `dateComponents`，自己組字串。查：`grep -rn 'DateFormatter\|ISO8601' Sources`。
- `contentsOfDirectory` 的順序：兩邊都不保證，Linux 上常常不是字母順序。輸出要固定時自己排序；macOS 的輸出順序也會跟著變，要告訴使用者。

### 3. 修改

- 差異集中在**一個檔**（例如 `Platform.swift`），其他檔呼叫它，不要在各處加 `#if`。
- `Package.swift` 的 `platforms:` 只列 Apple 平台，Linux 不用寫，也不會被擋。
- 只有 macOS 才有的功能，在 Linux 上明確失敗並說明原因，不要安靜地略過。

### 4. macOS 上測試全過

`swift test`。改寫成兩種做法的地方（例如自己寫的 SHA-256），Linux 用的那一份也要在 macOS 上測到，和原本的結果比對。

### 5. Linux 上編譯與測試

⚠️ **編得過不算完成，測試要在 Linux 上跑。** 有 Docker 或 Apple 的 `container` 時：

```bash
container run --rm -c 4 -m 8g -v "$PWD:/src" docker.io/library/swift:<版本> bash -c 'cp -r /src /work && cd /work && rm -rf .build && swift test'
docker run --rm -v "$PWD:/src" swift:<版本> bash -c 'cp -r /src /work && cd /work && rm -rf .build && swift test'
```

- 最低版本與發布用的版本各跑一次。可用的映像檔在 <https://hub.docker.com/_/swift>；沒有那一個修訂版本時，用同一個次版本裡有的。
- 複製到 `/work` 再編，才不會把 Linux 的 `.build` 寫進 Mac 的目錄。
- 容器裡預設是 root，權限擋不住它：測「沒有權限的檔」的測試會失敗。改用一般帳號跑（`useradd -m tester`，再 `su tester -c …`）。
- 失敗時先分清楚是程式還是測試的問題。常見的是測試自己靠 macOS 的行為：資料夾列出的順序、檔名的重音形式、只有 macOS 有的檔案屬性。
- 停在下載相依套件而主機上網正常時，是容器的網路，不是程式。換個網路或先在主機下載好再掛進去。
- 沒有容器時，用 `swift-devtools:swift-linux-build` 至少確認編得過，並照實說測試沒有在 Linux 上跑。

## 完成前確認

- [ ] macOS 上 `swift test` 全過
- [ ] 改到 macOS 版行為的地方（排序、訊息、檔名的比對）都列給使用者看
- [ ] Linux 上 `swift test` 全過，或寫明哪些沒跑、為什麼
- [ ] `grep -rn 'import Glibc' Sources` 的每一處旁邊都有 `Musl`
- [ ] README（沒有就建一個）寫了支援哪些系統，以及哪些功能只有 macOS 有
