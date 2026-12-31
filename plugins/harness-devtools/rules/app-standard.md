# macOS App 的標準安排（以 Orca 為標竿）

新做的 macOS App，以及會替使用者安裝 App 的 plugin，都照這份安排。標竿是 [Orca](https://github.com/stablyai/orca)：由 GitHub Release 發布，同時有視窗、選單列與命令的 App。「Orca 的做法」一欄是 2026-12-31 在一台 Mac 上查 1.4.328 的結果，不是它的文件寫的。

**適用範圍**：直接下載或由 plugin 安裝的 macOS App。iOS App 不適用。App Store 與 TestFlight 版由 Apple 簽章、安裝與更新，plugin 不替換它們。只裝在自己裝置上的 App，不必用 Developer ID 簽章與公證。

## 安排

只有這七項，不得依性質相似類推。Orca 的其他做法不因此成為標準。

| 項目 | 標準 | Orca 的做法 |
|---|---|---|
| App 的位置 | `/Applications/<名稱>.app`，路徑固定，不含版本 | `/Applications/Orca.app`，擁有者是安裝的帳號，權限 755 |
| 命令 | 程式放在 App 裡，外面只有一個連結；編譯出來的程式放 `Contents/Helpers`，腳本放 `Contents/Resources/bin` | `/usr/local/bin/orca` 連到 App 裡的腳本 `Contents/Resources/bin/orca` |
| 輔助 App | 包在主 App 裡，不另外裝；放 `Contents/Helpers`，用 `SMAppService.loginItem` 登記的放 `Contents/Library/LoginItems` | `Orca Agents.app` 在 `Contents/Helpers`，`Orca Menu Bar.app` 在 `Contents/Resources` |
| 資料 | `~/Library/Application Support/<名稱>`，建立時設成只有本人能讀（700）；可以重建的放 `~/Library/Caches`。有沙盒的 App，這兩個資料夾在它自己的容器裡，所以路徑用 `FileManager` 取得，不寫死 | 資料夾與權限相同；快取兩處都有 |
| 簽章 | Developer ID、強化執行階段、公證，票據附在 App 上 | 相同 |
| 更新 | 整個 App 在原位置換掉，命令與輔助 App 跟著換 | 更新設定的來源是 GitHub Release；命令與輔助 App 都在 App 裡 |
| 設定 | 存在 `UserDefaults` 或上面的資料資料夾，不寫進 App 裡（會破壞簽章）；更新與重裝後都還在 | 看檔名是存在資料的資料夾（`profiles/` 裡的資料庫） |

命令和輔助 App 都在同一個 App 裡，所以安裝的版本一定相同，也只要公證、替換一次。簽章仍要由內而外逐一簽，見 [`app-deploy`](../skills/app-deploy/SKILL.md)。

## 刻意與 Orca 不同的地方

- **編譯的程式與輔助 App**：Orca 有些放在 `Contents/Resources`。Apple 規定那裡放資源，程式放錯位置可能在簽章或公證時出問題，所以不照做。
- **命令的連結**：Orca 放 `/usr/local/bin`，那裡要管理者密碼。由 plugin 自動安裝的放 `~/.local/bin`，不必問密碼。
- **密碼與金鑰**：放鑰匙圈，不放在資料的資料夾。
- **權限**：Orca 的終端機要代別的程式取用麥克風、行事曆等，所以宣告得多。其他 App 只宣告自己用到的。

## 由 plugin 安裝 App 時

1. **位置寫在 plugin 裡**，README 也寫明。
2. **先看有沒有裝過**：查 `/Applications`、`~/Applications` 與這個 App 以前用過的位置。
   - 在其中一個「應用程式」資料夾：更新那一份，不另裝一份。
   - 兩個「應用程式」資料夾都有：停下，列出兩份的位置與版本，請使用者選要留哪一份；不自己選，也不刪。
   - 在 plugin 以前用的其他位置（例如 `~/.local/libexec`）：搬到 `/Applications`。把命令的連結改指新位置，確認新版能用、「登入時開啟」與系統權限仍然有效，才移除舊的那一份。
   - 在使用者自己選的位置：更新那一份，不搬。
3. **不能寫入 `/Applications` 時停下**，說明原因，並給兩個選擇：請管理者安裝，或由使用者指定裝在 `~/Applications`。使用者選了才裝。已經裝在 `/Applications` 的那一份無法更新時也停下，不在 `~/Applications` 另裝一份。
4. **系統的「App 管理」權限**：資料夾可以寫入，替換仍可能被它擋下。由同一個開發者簽章的程式替換，通常不受影響。被擋下時請使用者到「系統設定 → 隱私權與安全性 → App 管理」決定，不要繞過。
5. **安裝程式會檢查資料夾能不能被別人改寫時**：`/Applications` 本來就讓管理者群組寫入，只替這一個資料夾開例外。App 本身與裡面的檔案不可讓群組或其他人寫入。管理者仍能換掉整個 App，所以每次更新前都重新核對。
6. **放進去之前核對**簽章、團隊、識別碼、公證與版本；同名但不是自己的 App 不覆寫。
7. **命令的連結**：同名的連結已經指向這個 App（含它以前的位置）時，更新那個連結；要管理者密碼才能改時，停下告訴使用者。指向別的東西，或是一般檔案時，不覆寫，回報衝突。`~/.local/bin` 不在 `PATH` 時告訴使用者怎麼加，不自己改 shell 設定。
8. **替換的步驟**照 [`app-update`](../skills/app-update/SKILL.md)〈安裝時直接取代〉。App 正在做不能中斷的事（例如連線中）時，不自動中斷它：這次先不換，告訴使用者，下次再試。使用者自己按下更新時，可以在時限內先收尾再換。

## 為什麼

2026-12-31 更新 Che VPN 時，發現 plugin 把 App 裝在 `~/.local/libexec` 底下以版本命名的資料夾：「應用程式」裡找不到，每一版的路徑都不同，舊版一直累積。維護者指定以 Orca 為標竿（#127）。
