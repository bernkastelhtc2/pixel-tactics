# 像素戰棋原型（Godot 4.8）

原創像素風等角戰棋戰鬥原型，用來驗證「兵種相剋 + 高低差 + 背擊 + 擊退」的手感。

![戰鬥畫面](docs/screenshots/screenshot-preview.png)
![開始畫面](docs/screenshots/screenshot-start.png)

## 怎樣玩

**方法一（推薦）：用 Godot 打開**
1. 到 https://godotengine.org/download 下載 Godot 4.8（標準版，免安裝）。
2. 打開 Godot → 「匯入」→ 選本資料夾的 `project.godot`。
3. 按右上角 ▶（或 F5）開始。

**方法二：網頁版**
網頁版的建置檔放在 `gh-pages` 分支。若已開啟 GitHub Pages，可直接在瀏覽器遊玩。
本機執行：取出 `gh-pages` 分支後在該資料夾執行 `python3 -m http.server 8000`，再開 http://localhost:8000 （直接雙擊 index.html 不行）。

## 操作
- 點我方角色 → 點藍色格移動（點自己＝原地）→ 選「攻擊 / 技能 / 待機」。
- 選目標時滑鼠移上去會顯示傷害預覽；手機上第一下預覽、第二下確認。
- 待機時要選朝向：背面受擊 ×1.3、側面 ×1.15。
- 右鍵：取消 / 返回。全部角色行動完會自動進入敵方回合。
- 勝利條件：擊敗守將葛雷德或全滅敵人。

## 規則重點
- 相剋：劍剋槍、槍剋騎、騎剋劍、弓剋飛騎（×1.3 / 被剋 ×0.7）
- 高低：每高一級 ×1.1（上限 ×1.3），由低打高每級 ×0.9；弓手站在高度 2 以上射程 +1
- 卡隆的「突刺擊退」可把敵人推 1 格：撞牆或撞人受 10% 最大 HP 傷害；推落高台每級 10%；推下懸崖直接退場（首領免疫）
- 草叢防禦 +20%，淺水防禦 −10%

## 程式結構
- `scripts/core/`：純規則（地圖、角色、傷害、AI），不依賴畫面
- `scripts/view/`：等角繪圖、像素角色（全部以程式繪製）、介面
- `tests/run_tests.gd`：`godot --headless --script tests/run_tests.gd`

字體：Fusion Pixel 12px 繁中（SIL OFL 1.1，見 `fonts/OFL.txt`）。
