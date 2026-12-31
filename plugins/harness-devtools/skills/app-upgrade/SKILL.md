---
name: app-upgrade
description: 替 macOS App 設計更新程序：看它現在怎麼發布、有沒有更新機制，沒有時主動提出建議，記下決定，加上「有新版時提示，按一下才更新」，再實際更新一次測試。使用者問 App 怎麼更新、要加「檢查更新」、或 App 要從 GitHub Release 公開下載而還沒有更新機制時使用。更新這台 Mac 上已安裝的 App 用 app-update；發布新版用 app-deploy；iOS App 不適用。
---

# 設計 App 的更新程序

使用者下載 App 之後怎麼拿到下一版，要在**第一次發布之前**決定：第一版沒有更新機制，裝了它的人之後也收不到。這裡負責提出、記錄、加上、測試；不發布。

## 共用程式

以下用 `app_tools` 代表這個指令。shell 函式不會留到下一次 Bash 呼叫，每次都要重新定義：

```bash
app_tools() {
  xcrun swift run -c release --package-path "${CLAUDE_PLUGIN_ROOT}/app-tools" \
    --scratch-path "$HOME/Library/Caches/harness-devtools/app-tools" app-tools "$@"
}
CATALOG="${CLAUDE_PLUGIN_ROOT}/templates/app/question-catalog.json"
TEMPLATE="${CLAUDE_PLUGIN_ROOT}/templates/app/update-prompt"
```

## 1. 看現況

1. `app_tools decisions find --from "$PWD"` 找 App 根目錄。結束碼 1 代表找不到，停下；3 代表有兩個以上，請使用者選。
2. `app_tools decisions check --catalog "$CATALOG" --project-dir <根目錄> --platforms <平台>`，看 `distribution` 與 `update_prompt`。平台用 `app_tools project-info --project-dir <根目錄>` 取得。它以 3 結束時加上 `--scheme`；以 4 結束時，只有 `project.yml` 就先執行 `xcodegen generate`，其他情況從專案檔的 `SUPPORTED_PLATFORMS`、`SDKROOT` 或 `project.yml` 判斷平台，看不出來就問。
3. 讀專案，回答三件事：
   - **現在由誰更新**：Sparkle、自己寫的更新程式、安裝程式、Homebrew，或帶著它的外掛。
   - **發布到哪個 repo，公開嗎，發布過了沒有**：`gh repo view --json nameWithOwner,visibility`、`gh release list`。還沒有 repo 就問要放哪裡，更新清單的網址要用到。**私有的 repo 停下**：使用者沒有登入，讀不到更新。發布過的版本沒有更新機制時，那些使用者要自己再下載一次，要告訴使用者。
   - **更新時什麼不能中斷，更新後什麼要重新確認**：連線、錄音、沒存的內容；背景服務、系統權限、要重新啟動的其他程式。程式裡看不出來的就問。

| 現況 | 做什麼 |
|---|---|
| 只發布到 TestFlight 或 App Store | 說明由 Apple 更新，到此為止 |
| 只裝在自己的裝置 | 說明不需要，到此為止 |
| 已經用 Sparkle | 保留它，`update_prompt` 記 `true`，再做步驟 5。設定和範本不同的地方列給使用者看，不自己改 |
| 有別的更新機制，或由別的程式放進這台 Mac | 保留那個方式，`update_prompt` 記 `false`，原因寫明由誰更新，到此為止 |
| 公開下載，沒有更新機制 | 做完全部步驟 |

## 2. 提出並記下決定

`update_prompt` 還沒決定時才問，`distribution` 也沒決定就一起問，並先寫入 `distribution`。已經記為 `false` 而使用者現在要加時，先說出當時的原因，他確認後改寫。說明建議、理由與代價，問一次：

- **建議**：有新版時提示，使用者按一下才更新。不建議背景自動安裝：更新會中斷正在做的事，而當下沒有人在看。
- **代價**：App 會多一個套件（Sparkle）；使用者要保管一把簽章金鑰，並自己備份。
- 同一則訊息裡一起問步驟 1 找到、只有他知道的事。

```bash
app_tools decisions set --catalog "$CATALOG" --project-dir <根目錄> --platforms <平台> \
  --key update_prompt --value true --reason "<使用者的理由>"
```

不提供時寫 `false`，原因寫明由誰更新。他沒回答就維持未決定，不要代填。

## 3. 簽章金鑰

照 [範本說明](../../templates/app/update-prompt/README.md#簽章金鑰) 取得工具，先看有沒有。有就用，只取公開的部分。

**沒有時先問再建立。** 說明三件事：它會存進登入鑰匙圈；所有 App 可以共用；弄丟了，已安裝的版本要很久才能再更新，所以要備份。備份由使用者自己匯出。**不要印出、複製或匯出私密的部分。**

鑰匙圈跳出授權視窗時，由使用者決定。

## 4. 加上機制

讀 [範本說明](../../templates/app/update-prompt/README.md)，列出要加的檔案、要改的設定與選單位置。既有的 App 等使用者同意後才動手；維持說明裡「必須維持的行為」。

- 步驟 1 找到「更新前要做完的事」時，寫成函式傳給 `finishWork`。它要有時限：對方不回應時也要結束，否則 App 會一直等。使用者自己結束 App 時不會執行它，所以先確認 App 平常結束時也會做這些事。
- 加完執行 `app_tools decisions verify`。結束碼 5 就停下修正。1 代表還有題目沒決定，只剩別的題目時可以繼續，列在回報裡。
- 再對每個平台建置一次。

## 5. 實際更新一次

建置成功不代表能更新。在暫存資料夾做，不碰已安裝的那一份：

1. 照 [建置與簽章](../../templates/app/update-prompt/update-feed.md#建置與簽章) 做兩次，每次用各自的 `WORK`，不比對上一版的簽章身分。`CURRENT_PROJECT_VERSION` 一次是 1、一次是 2，再讀兩份的 `CFBundleVersion` 確認真的不同。要用 Developer ID 簽，臨時簽章和正式發布的條件不同。小的那份複製一份備用，步驟 4 要用。Bundle ID 改成測試用的，例如後面加 `.updatetest`；沿用原本的，會讀寫這個 App 真正的資料，換簽章時 macOS 也會跳出授權視窗。
2. 把大的那份壓成 ZIP，照 [產生清單](../../templates/app/update-prompt/update-feed.md#產生清單) 做，`--download-url-prefix` 寫 `http://127.0.0.1:<埠>/`。在那個資料夾執行 `python3 -I -m http.server <埠> --bind 127.0.0.1`。
3. 開啟小的那份：`open -n <App> --args -SUFeedURL http://127.0.0.1:<埠>/appcast.xml`，請使用者按「檢查更新…」並安裝。確認重新打開的是新版，`finishWork` 的事有做完。
4. **試一次必須拒絕的**：改掉清單裡的一個字，開備用的那一份檢查一次。要顯示錯誤，App 沒有變，還能開啟。
5. 有背景服務或系統權限的 App，更新後確認它們仍然有效。這一項和 App 的簽章與安裝位置有關，沒試過不要說沒問題。

App 不允許用 `http` 讀取時，只在這兩份測試版的 Info.plist 加 `NSAppTransportSecurity` 的 `NSAllowsLocalNetworking`，不要留在專案裡。

做完刪掉暫存檔，關掉那個伺服器。

## 回報

列出：現在由誰更新、記下的決定、加了哪些檔案、步驟 5 每一項「通過」「沒過」或「沒做」。沒做的不能寫成通過。提醒兩件事：金鑰有沒有備份；下一步是 `/harness-devtools:app-deploy`，它會在發布時附上更新清單。
