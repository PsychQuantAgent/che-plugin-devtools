---
name: swift-linux-build
description: |
  在 Mac 上用官方的 Static Linux SDK，把 Swift 命令列工具編成 x86-64 與 ARM64 的 Linux 執行檔：靜態連結，任何 Linux 與 WSL 都能直接跑，使用者不必安裝 Swift。編好後在 Linux 裡實際執行一次。
  Use when: 「編 Linux 版」「產出 Linux 執行檔」「build for Linux on a Mac」「cross-compile Swift」「Linux 使用者不想裝 Swift」「static-linux」。程式在 Linux 上編不過時用 swift-linux-port。
argument-hint: "[product 名稱；不寫就全部]"
allowed-tools: Read, Bash, Grep, Glob, AskUserQuestion, TaskCreate, TaskUpdate
---

# 在 Mac 上編 Linux 的執行檔

編出來的檔不依賴系統的任何函式庫，連 C 函式庫都包在裡面，所以同一個檔在 Debian、Alpine、Fedora 與 WSL 都能跑。限制是不能用 `dlopen`：執行時才載入外掛或動態函式庫的程式不適用。

## 步驟

用 `TaskCreate` 建立下面的工作，一列一項；這個 session 沒有 `TaskCreate` 時，照順序逐項做並回報。

| # | 工作 | 類型 |
|---|---|---|
| 1 | 找一組版本相同的工具鏈與 SDK | 機械 |
| 2 | 兩個架構各編一次 | 機械 |
| 3 | 去掉除錯資訊 | 機械 |
| 4 | **⚠️ 在 Linux 裡實際執行** | **驗證** |
| 5 | 回報 | 機械 |

### 1. 找一組版本相同的工具鏈與 SDK

```bash
swiftly list
swift sdk list
```

要有一個版本**同時**出現在兩份清單，例如 `Swift 6.4.1` 與 `swift-6.4.1-RELEASE_static-linux-0.1.0`。下面把版本叫 `V`，把第二份清單裡的全名叫 `SDK`。沒有的話先做 `swift-devtools:swift-install` 第 4 步。Xcode 的 `swift` 不能用，版本號相同也一樣。

### 2. 兩個架構各編一次

```bash
V=6.4.1
SDK=swift-6.4.1-RELEASE_static-linux-0.1.0
swiftly run swift build -c release --swift-sdk "$SDK" --triple x86_64-swift-linux-musl "+$V"
swiftly run swift build -c release --swift-sdk "$SDK" --triple aarch64-swift-linux-musl "+$V"
```

- 第一次會連相依套件一起編，一個架構約幾分鐘。兩個不要同時編，它們共用 `.build`。
- SDK 寫全名。只寫 `--swift-sdk x86_64-swift-linux-musl` 時，裝了兩版 SDK 就會失敗，或挑到另一版。
- 只編一個 product 時加 `--product <名稱>`。
- `+版本` 只影響這一次，不改使用者的預設版本。

**執行檔在哪裡，問 SwiftPM，不要寫死路徑。** 位置會隨 Swift 的版本改變：官方說明寫 `.build/x86_64-swift-linux-musl/release/`，6.4 實際在 `.build/out/Products/Release-staticlinux-x86_64/`；`.build/release` 只指到最後編的那一個架構。

```bash
swiftly run swift build -c release --swift-sdk "$SDK" --triple x86_64-swift-linux-musl --show-bin-path "+$V"
```

編譯失敗時看第一個 `error:`：

| 訊息 | 原因 |
|---|---|
| `no such module 'CryptoKit'`、`'Darwin'`、`'Glibc'` | 程式還不支援，做 `swift-devtools:swift-linux-port` |
| `compiled module was created by a different version of the compiler` | 用到 Xcode 的 `swift`，或工具鏈與 SDK 版本不同，回第 1 步 |
| `no such module 'Testing'` 或 `'XCTest'` | 這個 SDK 不含測試的函式庫，測試編不進來。在有 Swift 的 Linux 容器裡跑 `swift test`，做法在 `swift-devtools:swift-linux-port` 第 5 步 |
| 連結時找不到 `-l…` | 用到系統的 C 函式庫。SDK 只附 libxml2、zlib、curl 等少數幾個，其餘要自己編成靜態的 |

### 3. 去掉除錯資訊

帶除錯資訊的檔很大：有 Foundation 的工具實測 162 MB，去掉後約 60 MB，gzip 之後約 23 MB。用工具鏈自己的 `llvm-objcopy`，macOS 的 `strip` 不認得 Linux 的檔：

```bash
NAME=<名稱>
for ARCH in x86_64 aarch64; do
  BIN="$(swiftly run swift build -c release --swift-sdk "$SDK" --triple "$ARCH-swift-linux-musl" --show-bin-path "+$V")"
  mkdir -p "dist/linux-$ARCH"
  swiftly run llvm-objcopy --strip-all "$BIN/$NAME" "dist/linux-$ARCH/$NAME" "+$V"
  file "dist/linux-$ARCH/$NAME"
done
```

**有資源檔的程式**：`$BIN` 裡有 `*.bundle` 或 `*.resources` 時，一起複製到執行檔旁邊。少了它，執行檔照樣編得出來、`--version` 也正常，讀資源時才當掉。

`dist/` 不該進版本控制，`.gitignore` 沒有就提醒使用者。


`file` 要印出 `ELF 64-bit`、正確的架構與 `statically linked`。要留著除錯資訊查當機時，把沒有去掉的那一份另外收好。

### 4. 在 Linux 裡實際執行

⚠️ **這一步不可跳過。** 編得過不代表跑得起來。測的是第 3 步之後、真的要交給使用者的那一份。

```bash
for IMAGE in alpine:3 debian:12-slim; do
  container run --rm --arch arm64 -v "$PWD/dist/linux-aarch64:/d" "docker.io/library/$IMAGE" "/d/$NAME" --version
  container run --rm --arch amd64 -v "$PWD/dist/linux-x86_64:/d" "docker.io/library/$IMAGE" "/d/$NAME" --version
done
# 會寫出時間的命令，在沒有時區資料而指定了時區的系統上跑一次：結束碼 133 是當掉，做法見 swift-linux-port 的「時區」
container run --rm --arch arm64 -e TZ=Asia/Taipei -v "$PWD/dist/linux-aarch64:/d" docker.io/library/alpine:3 "/d/$NAME" <命令>; echo "exit $?"
# 一個真的會讀檔的命令：把資料也掛進去，只比標準輸出（container 的進度訊息在標準錯誤）
container run --rm --arch arm64 -v "$PWD/dist/linux-aarch64:/d" -v "<資料目錄>:/data" docker.io/library/alpine:3 "/d/$NAME" <命令> /data > linux.txt
```

- 用 Docker 時把 `container` 換成 `docker`，`--arch amd64`、`--arch arm64` 換成 `--platform linux/amd64`、`--platform linux/arm64`。Apple Silicon 的 Mac 靠 Rosetta 跑 x86-64 的那幾行。
- Alpine 與 Debian 各跑一次：前者用 musl，後者用 glibc，都能跑才表示真的不依賴系統。
- `--version` 之外，再跑**至少一個真的會讀檔、有輸出的命令**，和 macOS 版的輸出比對，相同才算過。檔案裡放中文與重音字母。有資源檔時，選一個會讀到它的命令。
- 沒有容器時，找一台 Linux（`ssh`）跑；都沒有就回報「沒有在 Linux 上執行過」，不要說已經完成。

### 5. 回報

列出每個檔的路徑、架構、大小、SHA-256（`shasum -a 256`），以及在哪些系統上跑過什麼命令。

## 發布時要注意

這個 skill 只產出檔案，不發布。放進 GitHub Release 之前：

- 一個架構一個檔，檔名寫明系統與架構，例如 `tool-linux-x86_64`。有資源檔時，和執行檔包成一個 `tar.gz`。
- Linux 沒有 Apple 的簽章與公證。下載端至少要核對 SHA-256，而那個值要放在下載端**自己的**程式或 lock 檔裡，不能只和執行檔放在同一個地方。
- 版本要和 macOS 版相同，從同一個 commit 編。

新建命令列工具用 `harness-devtools:cli-new-app`，發布 macOS 版用 `harness-devtools:cli-deploy`；Linux 的檔要自己加進那個 release。
