# macOS App 的標準安排（以 Orca 為標竿）

新做的 macOS App，以及會替使用者安裝 App 的 plugin，都照這份安排。標竿是 [Orca](https://github.com/stablyai/orca)：它是由 GitHub Release 發布、同時有視窗、選單列與命令的 App。「Orca 的做法」一欄是 2026-12-31 在一台 Mac 上查 1.4.328 的結果，不是它的文件寫的。

## 安排

只有這七項，不得依性質相似類推。Orca 的其他做法不因此成為標準。

| 項目 | 標準 | Orca 的做法 |
|---|---|---|
| App 的位置 | `/Applications/<名稱>.app`，路徑固定，不含版本 | `/Applications/Orca.app`，擁有者是安裝的帳號，權限 755 |
| 命令 | 程式放在 App 裡，外面只有一個連結；編譯出來的程式放 `Contents/MacOS` 或 `Contents/Helpers`，腳本放 `Contents/Resources/bin` | `/usr/local/bin/orca` 連到 App 裡的 `Contents/Resources/bin/orca` |
| 輔助 App | 包在主 App 裡，不另外裝 | `Orca Menu Bar.app` 在主 App 的 `Contents/Resources` |
| 資料 | `~/Library/Application Support/<名稱>`，只有本人能讀（700）；可以重建的放 `~/Library/Caches` | 資料夾與權限相同；快取兩處都有 |
| 簽章 | Developer ID、強化執行階段、公證，票據附在 App 上 | 相同 |
| 更新 | 整個 App 在原位置換掉，命令與輔助 App 跟著換 | 更新設定的來源是 GitHub Release；命令與輔助 App 都在 App 裡 |
| 設定 | 使用者的選擇由 App 自己保存，更新與重裝後都還在 | 看檔名是存在資料的資料夾（`profiles/` 裡的資料庫），不在 App 裡 |

命令和輔助 App 都在同一個 App 裡，所以版本一定相同，也只要簽章、公證、替換一次。

## 刻意與 Orca 不同的地方

- **命令的連結放哪裡**：Orca 放 `/usr/local/bin`，那裡要管理者密碼。由 plugin 自動安裝的放 `~/.local/bin`，不必問密碼；已經有連結時沿用原本的位置。
- **密碼與金鑰**：放鑰匙圈，不放在資料的資料夾。
- **權限**：Orca 的終端機要代別的程式取用麥克風、行事曆等，所以宣告得多。其他 App 只宣告自己用到的。

## 由 plugin 安裝 App 時

1. **位置寫在 plugin 裡**，README 也寫明。不要讓使用者去找。
2. **先看有沒有裝過**：查 `/Applications`、`~/Applications` 與這個 App 以前用過的位置。已經有一份就更新那一份，不另裝一份。以前的位置不是「應用程式」資料夾（例如 `~/.local/libexec`）時，搬到 `/Applications`，舊的那一份等新版確認能用之後才移除。
3. **不能寫入 `/Applications` 時停下**，說明原因，並告訴使用者可以怎麼做。不要改裝到別處，也不要自己提高權限。使用者自己選了 `~/Applications` 時照他的。
4. **寫入權限的檢查**：`/Applications` 本來就讓管理者群組寫入，檢查時只替這個資料夾本身開例外。App 和裡面的檔案，仍然只能由安裝的帳號改寫。
5. **放進去之前核對**簽章、團隊、識別碼、公證與版本；同名但不是自己的 App 不覆寫。
6. **替換的步驟**照 [`app-update`](../skills/app-update/SKILL.md)〈安裝時直接取代〉。App 正在做不能中斷的事（例如連線中）時，等它結束再換。

## 為什麼

2026-12-31 更新 Che VPN 時，發現 plugin 把 App 裝在 `~/.local/libexec` 底下以版本命名的資料夾：「應用程式」裡找不到，每一版的路徑都不同，舊版一直累積。維護者指定以 Orca 為標竿（#127）。
