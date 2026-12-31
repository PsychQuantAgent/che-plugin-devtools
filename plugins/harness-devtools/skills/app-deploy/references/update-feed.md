# 發布更新清單

用「更新提示」範本的 App（決定檔的 `update_prompt` 是 `true`）才需要。已安裝的 App 每天讀這份清單，所以**每一次發布都要附上**：漏掉一次，所有人就查不到更新。

App 用自己的更新機制時，照那個機制的說明，不用這一頁。

## 清單的網址

寫在 App 的 `SUFeedURL`，發布之後就不能換，舊版只認得原本的網址。

| repo | 網址 | 檔案放哪裡 |
|---|---|---|
| 只有一個 App | `https://github.com/<owner>/<repo>/releases/latest/download/appcast.xml` | 每個發行版本的附件 |
| 有兩個以上 | `https://raw.githubusercontent.com/<owner>/<repo>/<預設分支>/<App 資料夾>/appcast.xml` | repo 裡的檔案，發布之後才推上去 |

`releases/latest` 不包含搶先版（prerelease），所以搶先版不會推給一般使用者。

## 發布之前

1. **組建編號要比上一版大。** 已安裝的 App 比的是 `CFBundleVersion`，不是版本號。讀上一版的清單，和這次的 `project-info` 比較；沒有變大就停下，請使用者改：

   ```bash
   curl -fsSL <清單的網址> | grep -o '<sparkle:version>[^<]*'      # 第一次發布會是 404
   ```

2. **第一次發布**時，確認步驟 5「實際更新一次」（`/harness-devtools:app-upgrade`）做過了。沒做過就告訴使用者：第一版壞了，之後的修正也送不到。

## 建置與簽章

Sparkle 是內嵌的 framework，裡面還有輔助程式。不要逐一列進簽章清單，改用 Xcode 的匯出，它會把每一層重新簽好：

```bash
xcodebuild archive -quiet -packageAuthorizationProvider netrc -project <專案>.xcodeproj -scheme <scheme> \
  -destination 'generic/platform=macOS' -archivePath "$WORK/app.xcarchive" -derivedDataPath "$WORK/build" \
  CODE_SIGN_STYLE=Manual CODE_SIGN_IDENTITY="Developer ID Application" DEVELOPMENT_TEAM=<團隊識別碼>
xcodebuild -exportArchive -quiet -archivePath "$WORK/app.xcarchive" -exportOptionsPlist "$WORK/export.plist" -exportPath "$WORK/export"
mkdir "$WORK/release" && ditto "$WORK/export/<名稱>.app" "$WORK/release/<名稱>.app"
```

`export.plist` 的 `method` 是 `developer-id`，`signingStyle` 是 `manual`，`signingCertificate` 是 `Developer ID Application`，再加 `teamID`。

接著核對：`codesign --verify --deep --strict --all-architectures <App>`；`codesign -d --entitlements -` 要看得到沙盒與兩個 `mach-lookup` 名稱。**仍然要量閒置時的 CPU**，再回到公證。

ZIP 裡有符號連結，`verify-zip` 會拒絕，改照 [不支援的內容](distribution.md#工具不支援的內容) 檢查。

## 產生清單

公證、附票證、打包都完成之後才做：清單記的是那個 ZIP 的簽章，之後再改就不符。

```bash
BIN="$WORK/build/SourcePackages/artifacts/sparkle/Sparkle/bin"
mkdir "$WORK/feed" && cp "$WORK/output/<名稱>-<版本>.zip" "$WORK/feed/"
cp <說明檔> "$WORK/feed/<名稱>-<版本>.md"                    # 使用者在提示視窗看到的內容
"$BIN/generate_appcast" --embed-release-notes --link "https://github.com/<owner>/<repo>" \
  --download-url-prefix "https://github.com/<owner>/<repo>/releases/download/<標籤>/" \
  -o "$WORK/feed/appcast.xml" "$WORK/feed"
"$BIN/sign_update" --verify "$WORK/feed/appcast.xml"
```

金鑰從鑰匙圈讀，可能跳出授權視窗，由使用者決定。它警告金鑰和 App 裡的不同時停下：那樣的更新每一份都會被拒絕。

核對清單裡有這次的組建編號、這個 App 的 `sparkle:bundleIdentifier`、`sparkle:edSignature`，下載網址是這次的標籤。之後不要再編輯它，改一個字簽章就失效。

## 發布

- **只有一個 App**：把 `appcast.xml` 複製到 `$WORK/output`，和 ZIP 一起放進草稿。
- **有兩個以上**：先公開發行版本，確認 ZIP 下載得到，再把清單推到預設分支。順序反過來，使用者會看到一個下載不到的更新。推送要有使用者的同意。

公開之後，從 App 裡寫的網址讀回來，和本機那份比對：

```bash
curl -fsSL "$(plutil -extract SUFeedURL raw "$WORK/release/<名稱>.app/Contents/Info.plist")" | cmp - "$WORK/feed/appcast.xml"
```

不同或讀不到，就回報「已安裝的 App 還看不到新版」，不說發布完成。`raw.githubusercontent.com` 有約五分鐘的快取，過了再讀一次。
