# Drift Game (藤原填海)

簡介
--
這是一個以 Flutter 製作的 2D 小型賽車甩尾遊戲範例（Drift Game）。遊戲包含主選單、遊戲場景、音效與素材管理，適合作為學習 Flutter 遊戲開發（使用自訂遊戲 loop 或遊戲框架）的範本。

主要功能
--
- 主選單與遊戲開始流程
- 多張關卡或賽道（可擴充）
- 車輛控制與甩尾物理（簡化實作）
- 音樂與音效支援（assets/sounds）
- 資源管理：圖片、道具、音樂等

專案結構重點
--
- `lib/main.dart`：應用程式入口
- `lib/main_menu.dart`：主選單畫面
- `lib/game/`：遊戲邏輯與場景
- `lib/components/`：UI 與可重用元件
- `assets/images/`：遊戲用圖像（車輛、道具、賽道）
- `assets/sounds/`：背景音樂與音效

需求
--
- Flutter SDK（建議最新穩定版）
- 目標平台：Android / iOS / web / Windows（視專案已設定的平台而定）

快速開始
--
1. 取得套件依賴：

```bash
flutter pub get
```

2. 在模擬器或實機上執行（開發模式）：

```bash
flutter run
```

3. 編譯發行（例如 Android APK）：

```bash
flutter build apk --release
```

開發與測試
--
- 若要在特定裝置或平台測試，請先確定該平台的開發環境已正確安裝（Android SDK、Xcode、等）。
- 專案含有 `build/`、`android/`、`ios/` 等平台目錄，請依照 Flutter 官方文件進行平台特定設定。

資源與素材
--
- 圖片：放置於 `assets/images/`，子資料夾像 `car/`、`Props/` 用於分類。
- 音樂／音效：放置於 `assets/sounds/`，範例有 `bgm/` 等子資料夾。

自訂與擴充建議
--
- 新增賽道：在 `assets/images/` 新增賽道素材，並在 `lib/game/` 加入載入與關卡資料。
- 調整控制：可把車輛控制邏輯抽成可配置參數（牽引力、轉向靈敏度、漂移係數）。
- 儲存分數：可整合 `shared_preferences` 或遠端後端保存排行。

貢獻
--
歡迎提出 Issue 或 Pull Request，請包含重現步驟與 log（如果適用）。

授權
--
請在此處補上你想使用的 License（例如 MIT、Apache-2.0 等）。

聯絡
--
如有問題，請在專案的 Issue 頁面提出。

截圖（主選單 / 遊戲畫面）
--
以下為專案中的主選單與遊戲畫面範例截圖。要在 README 顯示實際圖片，請將截圖放到 `assets/images/screenshots/`，並命名為 `menu.png`（主選單）與 `game.png`（遊戲畫面）。

![主選單範例](assets/images/screenshots/menu.png)

![遊戲畫面範例](assets/images/screenshots/game.png)

---
