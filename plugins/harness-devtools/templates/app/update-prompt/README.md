# 更新提示（macOS）

App 每天查一次有沒有新版，有就跳出視窗，使用者按一下才下載、安裝並重新打開。用開源套件 [Sparkle](https://sparkle-project.org/)，開啟沙盒的 App 也能用。需要 macOS 14 以上。

## 什麼時候用

決定檔的 `update_prompt` 是 `true`，也就是從 GitHub Release 直接下載的 App。**要在第一次發布之前加上**，裝了沒有它的版本的人不會收到提示。

不要用在 TestFlight 或 App Store 的版本：Apple 會更新，而且不接受自己更新的 App。**macOS 版**兩邊都發布時，為 App Store 另開一個沒有這個範本的 target。只有 iOS 版走 TestFlight 時不必，範本只作用在 macOS。

## 複製哪些檔案

- 放進 App target：`AppUpdater.swift`、`CheckForUpdatesButton.swift`。都包在 `#if os(macOS)` 裡，用到它們的地方也要包。
- 放在專案根目錄：`Update-Info.plist`、`Update.entitlements`。
- `update-prompt.yml.template` 存成專案根目錄的 `update-prompt.yml`，代換下表的四個值，再在 `project.yml` 加上：

  ```yaml
  include:
    - update-prompt.yml
  ```

| 代換 | 內容 |
|---|---|
| `{{NAME}}` | target 名稱 |
| `{{SPARKLE_VERSION}}` | 現查：`gh api repos/sparkle-project/Sparkle/releases/latest --jq .tag_name` |
| `{{FEED_URL}}` | 更新清單的網址，見 [發布更新清單](update-feed.md#清單的網址) |
| `{{PUBLIC_KEY}}` | 簽章金鑰的公開部分，見下面 |

沒有用 XcodeGen 的專案，在 Xcode 裡加入 Sparkle 套件，再照這個檔案設定同樣的 build setting。

**App 已經有自己的 Info.plist 或權限檔時**，把這兩個檔案的內容併進去，並從 `update-prompt.yml` 刪掉對應的那一行。`project.yml` 用 `info:` 或 `entitlements:` 產生它們時，寫進那裡的 `properties`；直接改檔案，下次 `xcodegen generate` 就不見了。

照 App 的情況調整 `Update-Info.plist`：

| App | `SUEnableInstallerLauncherService` | `SUEnableDownloaderService` | `Update.entitlements` |
|---|---|---|---|
| 有沙盒，沒有網路權限 | 保留 | 保留 | 保留 |
| 有沙盒，有網路權限 | 保留 | 刪掉 | 保留 |
| 沒有沙盒 | 刪掉 | 刪掉 | 不用，並從 `update-prompt.yml` 刪掉 `CODE_SIGN_ENTITLEMENTS` 那一行 |

接到 App 上：

```swift
@State private var updater = AppUpdater()

// WindowGroup { … }
.commands { CommandGroup(after: .appInfo) { CheckForUpdatesButton(updater: updater) } }
```

選單列工具把 `CheckForUpdatesButton` 放進自己的選單。重新開啟之前有事要做完時，寫成一個函式再傳進去，例如 `AppUpdater(finishWork: disconnect)`：

- 使用者按「安裝並重新打開」之後執行，它結束之後 App 才會關閉。要有自己的時限，一直不結束，App 就一直等。
- 使用者按了安裝、下載完之後卻自己結束 App 時，新版照樣會裝上，但**不會執行它**。每次結束都要做的事放在 `applicationShouldTerminate`。

## 簽章金鑰

更新要用維護者的金鑰簽章，App 只接受這把金鑰簽的更新。一把可以給所有 App 用。工具在 Sparkle 的發行檔的 `bin` 裡，建置過一次之後也在 `<derivedData>/SourcePackages/artifacts/sparkle/Sparkle/bin`。

```bash
gh release download <版本> --repo sparkle-project/Sparkle --pattern 'Sparkle-<版本>.tar.xz'   # 解壓縮到新的暫存資料夾
generate_keys -p     # 已經有就印出公開的部分，沒有就說找不到
generate_keys        # 建立一把，存進登入鑰匙圈，印出公開的部分
```

- 私密的部分只留在鑰匙圈。備份由維護者自己用 `generate_keys -x <檔案>` 匯出，收到安全的地方，不放進 repo。
- **弄丟時**：改用新的金鑰，發布一個公證過、附好票證的 DMG，而且要由同一個開發者團隊簽。每一份已安裝的 App，從它第一次驗證不了清單算起，過了 20 天才會接受。所以備份比補救省事。

**App 信任的是這把金鑰，不是開發者憑證。** 更新檔是它簽的，就算換成別的開發者團隊，Sparkle 也會接受。所以金鑰要保管好；簽章身分（開發者團隊與 App 識別碼）有沒有換，由發布前的檢查擋下，見 [建置與簽章](update-feed.md#建置與簽章)。

## 失敗時

核對沒過、下載中斷、版本沒有比較新，都不會動到已安裝的 App。替換成功之後不留舊版；要退回舊版，到 GitHub Release 重新下載。

## 可以改什麼

按鈕的文字、選單的位置。Sparkle 自己的視窗有繁體中文，不必翻譯。

## 必須維持的行為

1. 使用者按下安裝之前，不安裝任何東西。不打開 `SUAutomaticallyUpdate` 與 `SUAllowsAutomaticUpdates`。
2. 更新檔與清單都要是 App 裡的公開金鑰簽的，清單要寫這個 App 的 Bundle ID。這三項檢查不關掉。
3. `AppUpdater` 從 App 開啟到結束只有一個。
4. 每次發布，組建編號（`CFBundleVersion`）都要變大。Sparkle 比的是它，不是版本號。

## 怎麼檢查

範本本身由 `scripts/test-app-update-template.sh` 檢查：建置一個沙盒 App，真的更新一次，再試六種必須拒絕的更新。

加進 App 之後，照 `/harness-devtools:app-upgrade` 的步驟 5，用這個 App 自己的兩個版本試一次。

**Xcode 停在下載套件**時，它在等鑰匙圈的授權視窗：下載公開套件之前，Xcode 會先找 github.com 的密碼。視窗可以按「拒絕」；`xcodebuild` 加上 `-packageAuthorizationProvider netrc` 就不會問。
