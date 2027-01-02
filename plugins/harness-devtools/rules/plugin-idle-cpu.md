# Plugin：沒人用的時候不用 CPU

這是發布的條件，不是建議。plugin 裝了以後，每個開著的 session 都會各啟動一份它帶的程式。每份只用 0.5%，40 個 session 就是 0.2 顆核心，而且沒有人看得出來是誰用的。

## 要量的

plugin 只有這四種東西會在沒人用的時候繼續執行，不得依性質相似類推：

| 東西 | 在哪裡找 | 怎麼量 |
|---|---|---|
| MCP server | `.mcp.json`、`plugin.json` 的 `mcpServers` | `--mcp -- <程式> [參數…]` |
| LSP server | `.lsp.json`、`plugin.json` 的 `lspServers` | `--pid <pid> --limit 0.01`，在開過對應檔案的 session 裡量 |
| monitor | `monitors/monitors.json`、`plugin.json` 的 `experimental.monitors` | `--run --limit 0.01 -- /bin/sh -c '<command>'` |
| hook 或 skill 留在背景的程式 | `"async": true` 的 hook；腳本裡的 `&`、`nohup`、`launchctl`、`Popen`、`spawn` | `--run --limit 0.01 -- <那個程式> [參數…]` |

- 這些欄位的值也可以是另一個 `.json` 檔或 `.mcpb`、`.dxt` 檔：照路徑找下去。`.mcpb` 與 `.dxt` 是壓縮檔，解開後量它的 manifest 寫的指令。
- **LSP server 不能用 `--run` 量。** 它收到第一個請求才開始工作，`--run` 不會送，所以一定顯示 0。
- 背景程式要量**它自己**，不是啟動它的腳本：腳本結束了，結果會是「沒有量到」。交給 launchd 的，量 plist 裡 `ProgramArguments` 的指令，或用 `--pid`。

門檻是一顆核心的 0.01%：這四種都可能一個 session 一份。整台電腦只會有一份的（例如 launchd 的常駐程式）用 0.1%。

不用量的：

- 用網址連的 MCP server，它不在這台電腦上執行。
- 執行完就結束的 hook。但是不要讓它太常執行：`matcher` 只選需要的工具。

四種都沒有時，回報寫「沒有會持續執行的程式」，不必量。

### 指令

```bash
xcrun swift '<harness-devtools 的資料夾>/scripts/check-cpu.swift' --mcp -- <程式> [參數…]
echo "exit: $?"
```

- `<harness-devtools 的資料夾>` 是這份規則所在的 `rules/` 的上一層。
- `.mcp.json` 裡的 `${CLAUDE_PLUGIN_ROOT}`，換成**被檢查的那個** plugin 的資料夾。
- 宣告裡有 `env`，或程式會讀 `CLAUDE_PLUGIN_ROOT`、`CLAUDE_PLUGIN_DATA`、`CLAUDE_PROJECT_DIR` 時，量的時候也要給，否則它可能沒有啟動，或以沒設定好的樣子通過：`-- /usr/bin/env 名稱=值 <程式>`。密碼與金鑰不要這樣寫，別的程式看得到；改成先設在環境變數裡。
- wrapper 會照 `plugin.json` 的版本下載 release，所以量還沒發布的版本時，直接量建置出來的執行檔。

## 什麼時候量

1. 第一次裝起來用之前，**包括還沒有 release、由原始碼安裝的**。自己的電腦也算。
2. 改了上面四種東西，或升了它用的 SDK 之後。
3. 推給別人之前。`plugin-deploy` 每次都量；`plugin-update` 在這四種東西或它們的程式有改時量。

| 結束碼 | 意思 | 做什麼 |
|---|---|---|
| 0 | 在門檻內 | 把那一行寫進回報 |
| 1 | 超過 | 停下，照 [閒置時的 CPU 用量](../docs/idle-cpu.md#沒過時怎麼找原因) 找原因，改好再量 |
| 2 | **沒有量到**，不是通過 | 停下，照印出的原因處理後再量 |

改不好或量不到時，把結果給使用者看：用了多少，或為什麼沒有量到。他看過之後明說照樣進行，才繼續，並把結果寫進 CHANGELOG。Claude 不自己決定，也不調高 `--limit`。

## 寫的時候

- 等通知，不要輪詢。沒有人用時還會醒來的計時器，先問這件事是不是非做不可。
- MCP server 用最新的 SDK。舊版的 Swift SDK 每 10 毫秒問一次有沒有輸入，在自己的程式裡看不到這一段。用 `/harness-devtools:mcp-update` 升級。
- 測試全過不代表閒置時沒事。單元測試看不到 CPU 用量。

## 為什麼有這一份

2027-01-03 發現，一個還沒有 release 的 plugin 裝了一天，每一份閒置時用 0.497% 的核心，每分鐘醒來 5,159 次。標準當時已經有了，但只接在 MCP 的流程裡，這個 plugin 沒有走那些流程，所以沒有人量過。換成新版 SDK 之後是 0.000%，每分鐘 1 次（#138）。

會持續執行的元件，依據是官方的 [plugin manifest 參考](https://code.claude.com/docs/en/plugins-reference)，2027-01-03 查的。
