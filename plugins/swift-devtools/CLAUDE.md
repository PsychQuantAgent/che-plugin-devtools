# swift-devtools — CLAUDE.md

## 這個 plugin 的邊界

**是**：與 Swift 語言、工具鏈、平台有關，而且每個 Swift 專案都可能遇到的工作。

**不是**：發布（`harness-devtools`）、SwiftUI 與 Apple 框架的寫法（Apple 的 Xcode plugin）、某一個專案自己的流程。

## 改 skill 之前

- 安裝方式、網址、版本號會變。**不把某一版的網址或檢查碼寫死**，寫怎麼從 swift.org 查到它。
- skill 裡的指令要在真的 package 上跑過才寫進去。官方頁面與實際行為不同時，寫實際的，並註明是哪一版。
- 名稱照 claude-code-logos 的 skill-best-practices Practice 9：`swift-` 開頭，物件在動詞之前。
