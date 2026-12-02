# 注音Na+ —— RIME 注音輸入法設定

一套開箱即用的 [RIME](https://rime.im) 注音輸入法設定，Windows（小狼毫 Weasel）與 macOS（鼠鬚管 Squirrel）共用同一份。

- **整句連打**：內建語言模型，長句選字更準
- **`Shift+1`～`6` 選字**：數字鍵留給注音，選字不必移動手
- **一個方案打多國語言**：注音之外，用前綴直接打英文、日文、韓文、拉丁、希臘、俄文
- **單按右 Shift 換語言**：注音 → 日文 → 韓文 → 英文，像系統內建輸入法一樣按一下就換
- **候選釋義**：日文／英文候選旁邊直接顯示中、英、日文解釋
- **`'/` 多功能選單**：日期時間、計算機、Unicode、UUID、時間戳、色碼轉換…
- **emoji 候選**、自訂短語（打 `email` 出信箱）、九套配色主題

## 安裝

一行指令。會自動備份你原本的 RIME 設定、保留打字詞頻，然後問你幾個選項。

**Windows**（在 PowerShell 貼上）

```powershell
irm https://raw.githubusercontent.com/NatLee/rime-setup/main/install.ps1 | iex
```

**macOS**（在「終端機」貼上）

```bash
bash -c "$(curl -fsSL https://raw.githubusercontent.com/NatLee/rime-setup/main/install.sh)"
```

**全新的電腦也可以直接跑**：輸入法本體和 git 沒裝的話，腳本會問一聲然後自動裝好，裝完就接著往下走，不用重開視窗。

| | Windows | macOS |
|---|---|---|
| 輸入法本體 | [小狼毫](https://rime.im/download/)：用 winget 裝，沒有 winget 就下載官方安裝檔（註冊成「中文（台灣）」輸入法） | [鼠鬚管](https://rime.im/download/)：有 Homebrew 就用 brew，沒有就下載官方安裝檔（要輸入登入密碼） |
| git | [Git for Windows](https://git-scm.com/download/win)：同上 | Apple 的 Command Line Tools：跳出的視窗按「安裝」，腳本會等它裝完 |

安裝程式要寫進 Program Files（`/Library`），所以 Windows 會跳一次「是否允許變更」、macOS 會要密碼。
已經裝好的話不會重裝；小狼毫建議 0.17 以上（主題用到的圓角／陰影／深色模式是新版功能）。
下載量約 100 MB（還要裝輸入法本體與 git 的話再多約 100 MB），第一次部署要編譯詞典，約 2～5 分鐘。

macOS 裝完還有兩個系統設定要手動改（腳本改不到）：

1. **系統設定 → 鍵盤 → 輸入方式**：關閉「使用大寫鎖定鍵切換輸入法」（否則 Caps Lock 被系統攔走，中英切換失效）
2. **系統設定 → 鍵盤**：開啟「將 F1、F2 等按鍵作為標準功能鍵」（否則 `F4` 叫不出方案選單；不想開就改用 `Ctrl+` `` ` ``）

### 安裝時可以選什麼

| 選項 | 可選的值 | 預設 |
|---|---|---|
| 主題 `theme` | `matcha`／`light`／`fluent`／`sakura`／`ocean`／`latte`／`lavender`／`mikan`／`mint`／`ink`／`paper`／`soda`／`lemon`／`peach`／`sky`／`contrast`／`dark`／`midnight`／`forest`／`plum`／`graphite`／`neon`／`terminal`／`cocoa`／`deepsea`／`wine`／`ember`／`aurora`／`classic`，長相見下方[主題](#主題) | `matcha` |
| 系統深色模式 `dark` | `auto` 系統切到深色模式時自動換成深色主題／`off` 永遠用上面選的主題 | `auto` |
| 候選排列 `layout` | `vertical` 直排／`horizontal` 橫排 | `vertical` |
| 候選字級 `size` | `small`／`medium`／`large` | `medium` |
| 候選字型 `font` | `huninn` 粉圓體（[jf open 粉圓](https://github.com/justfont/open-huninn-font)，沒裝會自動下載安裝，約 5 MB）／`system` 系統內建（正黑體、蘋方） | `huninn` |
| 翻頁提示 `paging` | `on` 候選不只一頁時顯示：Windows 是編碼列後面的頁碼 `ㄋㄧˇ · 2`＋右側可以點的 `< >`，macOS 是編碼列後面的 `‹ 2 ›`（第幾頁，前後還有候選的那邊加箭頭）／`arrows` 只有 `< >`、不顯示頁碼（Windows 限定）／`off` 不顯示 | `on` |
| 候選附帶 emoji `emoji` | `on`／`off` | `on` |
| 方案選單裡的語言 `langs` | `ja` 日文、`ko` 韓文、`en` 英文、`extra`（注音文、全形、符號…）任意組合；`none` 只留注音 | 全部 |
| 釋義語言 `gloss` | `zh`／`en`／`ja` | `zh` |
| 右 Shift 換語言 `cycle` | `on` 單按右 Shift 換下一個語言（注音 → 日文 → 韓文 → 英文 → 回到注音）／`off` 右 Shift 跟左 Shift 一樣切換中英 | `on` |
| 切換提示 `notify` | `on` 切換語言或中英時，在游標旁跳出提示（方案名稱、中／英圖示）／`off` 不跳 | Windows `off`、macOS `on` |
| 每頁候選數 `pagesize` | `4`／`5`／`6`：注音每一頁顯示幾個候選（用 ⇧1～⇧6 選字，所以最多 6 個；日文、韓文、英文等獨立方案不受影響） | `6` |
| 編碼列位置 `preedit` | `window` 打到一半的注音顯示在候選窗最上面那一行／`inline` 直接顯示在正在打字的位置，候選窗只剩候選（這時翻頁提示不會顯示） | `window` |

切換提示在 Windows 預設關：小狼毫 0.17.4 在提示還沒消失時，只要游標一動（例如按右 Shift 換語言後馬上按 ← →）
就可能整個當掉，所有程式的輸入法一起沒反應。想要提示可以在 `'/setup` 打開；原委見 [docs/GOTCHAS.md](docs/GOTCHAS.md) 的「切換提示」。

`langs` 決定的是「方案選單裡有哪些獨立方案」；主方案裡用前綴打日文／英文的功能不受影響。

### 主題

<table>
<tr>
<td align="center"><img src="docs/themes/NatMatcha.svg" width="250" alt="Nat Matcha"><br><code>matcha</code> 抹茶奶油（預設）</td>
<td align="center"><img src="docs/themes/NatLight.svg" width="250" alt="Nat Light"><br><code>light</code> 明亮</td>
<td align="center"><img src="docs/themes/NatSakura.svg" width="250" alt="Nat Sakura"><br><code>sakura</code> 櫻花</td>
</tr>
<tr>
<td align="center"><img src="docs/themes/NatOcean.svg" width="250" alt="Nat Ocean"><br><code>ocean</code> 海洋</td>
<td align="center"><img src="docs/themes/NatLatte.svg" width="250" alt="Nat Latte"><br><code>latte</code> 拿鐵</td>
<td align="center"><img src="docs/themes/NatLee.svg" width="250" alt="Nat Classic"><br><code>classic</code> 經典</td>
</tr>
<tr>
<td align="center"><img src="docs/themes/NatDark.svg" width="250" alt="Nat Dark"><br><code>dark</code> 深色</td>
<td align="center"><img src="docs/themes/NatMidnight.svg" width="250" alt="Nat Midnight"><br><code>midnight</code> 午夜</td>
<td align="center"><img src="docs/themes/NatFluent.svg" width="250" alt="Nat Fluent"><br><code>fluent</code> 低調</td>
</tr>
<tr>
<td align="center"><img src="docs/themes/NatLavender.svg" width="250" alt="Nat Lavender"><br><code>lavender</code> 薰衣草</td>
<td align="center"><img src="docs/themes/NatMikan.svg" width="250" alt="Nat Mikan"><br><code>mikan</code> 蜜柑</td>
<td align="center"><img src="docs/themes/NatForest.svg" width="250" alt="Nat Forest"><br><code>forest</code> 森林（深色）</td>
</tr>
<tr>
<td align="center"><img src="docs/themes/NatPlum.svg" width="250" alt="Nat Plum"><br><code>plum</code> 梅子（深色）</td>
<td align="center"><img src="docs/themes/NatMint.svg" width="250" alt="Nat Mint"><br><code>mint</code> 薄荷</td>
<td align="center"><img src="docs/themes/NatSoda.svg" width="250" alt="Nat Soda"><br><code>soda</code> 汽水（藍底＋珊瑚光棒）</td>
</tr>
<tr>
<td align="center"><img src="docs/themes/NatInk.svg" width="250" alt="Nat Ink"><br><code>ink</code> 水墨（黑白＋一點朱紅）</td>
<td align="center"><img src="docs/themes/NatPaper.svg" width="250" alt="Nat Paper"><br><code>paper</code> 宣紙（朱紅色條）</td>
<td align="center"><img src="docs/themes/NatGraphite.svg" width="250" alt="Nat Graphite"><br><code>graphite</code> 石墨（深色的低調）</td>
</tr>
<tr>
<td align="center"><img src="docs/themes/NatNeon.svg" width="250" alt="Nat Neon"><br><code>neon</code> 霓虹（深色）</td>
<td align="center"><img src="docs/themes/NatTerminal.svg" width="250" alt="Nat Terminal"><br><code>terminal</code> 終端機（深色）</td>
<td align="center"><img src="docs/themes/NatCocoa.svg" width="250" alt="Nat Cocoa"><br><code>cocoa</code> 可可（深色）</td>
</tr>
<tr>
<td align="center"><img src="docs/themes/NatLemon.svg" width="250" alt="Nat Lemon"><br><code>lemon</code> 檸檬</td>
<td align="center"><img src="docs/themes/NatPeach.svg" width="250" alt="Nat Peach"><br><code>peach</code> 蜜桃</td>
<td align="center"><img src="docs/themes/NatSky.svg" width="250" alt="Nat Sky"><br><code>sky</code> 晴空</td>
</tr>
<tr>
<td align="center"><img src="docs/themes/NatContrast.svg" width="250" alt="Nat Contrast"><br><code>contrast</code> 高對比</td>
<td align="center"><img src="docs/themes/NatDeepSea.svg" width="250" alt="Nat Deep Sea"><br><code>deepsea</code> 深海（深色）</td>
<td align="center"><img src="docs/themes/NatWine.svg" width="250" alt="Nat Wine"><br><code>wine</code> 酒紅（深色）</td>
</tr>
<tr>
<td align="center"><img src="docs/themes/NatEmber.svg" width="250" alt="Nat Ember"><br><code>ember</code> 餘燼（深色）</td>
<td align="center"><img src="docs/themes/NatAurora.svg" width="250" alt="Nat Aurora"><br><code>aurora</code> 極光（深色）</td>
</tr>
</table>

預覽圖是照配色畫出來的示意圖（`pwsh tools\theme-preview.ps1` 產生），不是螢幕截圖；實際的字型與間距以輸入法為準
（預設的候選字型是粉圓體，預覽圖裡用的是你瀏覽器的字型）。
選了淺色主題又開著「系統深色模式：跟隨」時，系統切到深色會自動換成 Nat Dark；標了「深色」的主題本身就是深色，不會被換掉。

### 重新選擇、重新安裝

**在輸入法裡打 `'/setup` 再按空白鍵**（或 `'/` → 設定 → 選項），會開一個視窗列出目前全部的設定。
Windows 上是一個用方向鍵操作的畫面，右邊用主題真正的顏色畫出候選窗，換到哪個主題就看到哪個：

<p align="center"><img src="docs/setup/setup-theme.png" width="820" alt="'/setup 選項畫面：左邊是分成外觀與輸入兩組的選項，右邊用 Nat Sakura 的顏色畫出候選窗"></p>

<table>
<tr>
<td align="center"><img src="docs/setup/setup-layout.png" width="400" alt="換成深色主題與橫排，預覽跟著變"><br>換主題、換直／橫排，預覽馬上跟著變</td>
<td align="center"><img src="docs/setup/setup-langs.png" width="400" alt="語言用核取方塊勾選，底下列出改了什麼"><br>語言用勾的；改了什麼列在下面</td>
</tr>
</table>

| 按鍵 | 作用 |
|---|---|
| `↑` `↓` | 移到上一項／下一項（數字鍵 `1`～`8` 可以直接跳） |
| `←` `→` | 換成前一個／下一個值，馬上生效在預覽上 |
| 空白鍵 | 「選單裡的語言」那一項：勾選／取消目前那一格 |
| `Backspace` | 這一項還原成進來時的樣子 |
| `Enter` | 套用。有改才會重新部署，沒改一秒內結束；視窗會自己關 |
| `Esc` | 取消，什麼都不改 |

macOS 上是同一個畫面（在「終端機」開；也可以用 `h` `j` `k` `l` 移動、`q` 取消）。

終端機不支援這個畫面時（視窗太小、很舊的主控台），會退回「輸入編號」的版本：列出 1～8 項，
輸入編號改那一項、直接按 Enter 套用。想強制用這個版本可以先設環境變數 `NA_PLAIN=1`。

Windows 上也可以用小狼毫自己的對話框：工作列的輸入法圖示按右鍵 →「輸入法設定」，可以勾選要哪些方案、
選配色。那邊選的會留著，更新不會蓋掉；之後在 `'/setup` 重選同一項，就改以 `'/setup` 為準。
（系統在深色模式、而且「系統深色模式」是跟隨系統時，候選窗固定顯示 Nat Dark，這時換主題要等系統切回淺色才看得到；
想在深色模式也用自己選的主題，把「系統深色模式」改成不跟隨。選項畫面在這個狀態下也會提醒。）

再跑一次安裝指令也是同一個畫面，差別是它會先更新到最新版。裝過的機器不會再備份一次。

不想連網也可以跑本機那一份：

- Windows：雙擊 RIME 使用者資料夾（預設 `%APPDATA%\Rime`）裡的 `na-setup.cmd`
- macOS：`bash ~/.na-plus/install.sh --local`

不想被問（固定選項、自動化）：

```powershell
# Windows：先設環境變數，或直接帶參數
$env:NA_THEME='dark'; $env:NA_EMOJI='off'; $env:NA_YES='1'
irm https://raw.githubusercontent.com/NatLee/rime-setup/main/install.ps1 | iex

& ([scriptblock]::Create((irm https://raw.githubusercontent.com/NatLee/rime-setup/main/install.ps1))) -Theme dark -Langs ja,en -Yes
```

```bash
# macOS
NA_THEME=dark NA_EMOJI=off NA_YES=1 bash -c "$(curl -fsSL https://raw.githubusercontent.com/NatLee/rime-setup/main/install.sh)"

bash ~/.na-plus/install.sh --local --theme dark --langs ja,en --yes
```

環境變數：`NA_THEME` `NA_DARK` `NA_LAYOUT` `NA_SIZE` `NA_FONT` `NA_PAGING` `NA_EMOJI` `NA_LANGS` `NA_GLOSS`，`NA_YES=1`＝不詢問（沒指定的沿用上次）。

### 更新

輸入法裡打 `'/git` 再按空白鍵。會拉取最新設定並套用，有檔案變動才重新部署；沒有更新時幾秒就結束、不打斷輸入法。

### 手動安裝（不用安裝腳本）

RIME 只認使用者資料夾**根目錄**的方案與設定檔，而這個 repo 為了好維護把檔案按功能分在 `rime/` 的子資料夾裡，
所以手動安裝要做的事就是「攤平複製」：

1. 取得這個 repo：`git clone https://github.com/NatLee/rime-setup.git`（或下載 ZIP 解壓）
2. 找到 RIME 使用者資料夾：Windows 預設 `%APPDATA%\Rime`（工作列圖示右鍵 →「用戶文件夾」）、macOS `~/Library/Rime`。
   **先把它整個備份起來**，然後關掉輸入法服務（Windows：工作列圖示右鍵 →「退出算法服務」）
3. 複製檔案：
   - `rime/lua/` 與 `rime/opencc/` → 整個資料夾複製過去（變成 `<使用者資料夾>/lua/`、`<使用者資料夾>/opencc/`）
   - `rime/` 底下**其他每個資料夾裡的檔案** → 全部直接放到使用者資料夾根目錄（不要帶子資料夾）
   - 在使用者資料夾建立兩個檔，把這套的全域設定與候選窗設定接進來（已經有這兩個檔的話，把 `__include` 那一行加到 `patch:` 底下）。
     **少了這一步，快捷鍵、方案清單、主題都不會生效**：

     ```yaml
     # default.custom.yaml
     patch:
       __include: na_default:/patch
     ```
     ```yaml
     # weasel.custom.yaml（只有 Windows 需要）
     patch:
       __include: na_weasel:/patch
     ```

   不想手動搬可以用 repo 內附的腳本（上面三件事它都會做），只複製、不動輸入法：
   `powershell -ExecutionPolicy Bypass -File scripts\rime-apply.ps1`（Windows）／`bash scripts/rime-apply.sh`（macOS）
4. （選用）調整選項：在使用者資料夾新增 `na_style.custom.yaml`（候選窗的長相），只寫想改的鍵，可用的鍵與值見 [rime/core/na_style.yaml](rime/core/na_style.yaml)。
   emoji 與釋義語言在 `na_input.custom.yaml`（鍵見 [na_input.yaml](rime/core/na_input.yaml)），方案選單裡的語言在 `na_menu.custom.yaml`（鍵見 [na_menu.yaml](rime/core/na_menu.yaml)），寫法相同：

   ```yaml
   patch:
     theme: NatLight        # NatMatcha／NatLight／NatFluent／NatSakura／NatOcean／NatLatte／NatLavender／NatMikan／NatMint／NatInk／NatPaper／NatSoda／NatLemon／NatPeach／NatSky／NatContrast／NatDark／NatMidnight／NatForest／NatPlum／NatGraphite／NatNeon／NatTerminal／NatCocoa／NatDeepSea／NatWine／NatEmber／NatAurora／NatLee
     theme_dark: NatDark    # 系統深色模式時用的主題
     font_point: 20         # 候選字級（macOS 是 mac_font_point）
     emoji: 0               # 1 開／0 關
   ```
5. （選用）把 `bopomo_onionplus_phrase.sample.txt` 複製成 `bopomo_onionplus_phrase.txt`，寫入自己的短語
6. **重新部署**：Windows 開始功能表 →「小狼毫輸入法」→「重新部署」（或工作列圖示右鍵）；macOS 輸入法選單 →「重新部署」

手動安裝沒有 `'/git` 更新功能（它靠安裝腳本產生的啟動器）；之後要更新就 `git pull` 再做一次步驟 3 與 6。

### 移除／還原

第一次安裝時，原本的設定被整個搬到旁邊的 `<使用者資料夾>.backup.<時間>`。要還原：
關掉輸入法服務、刪掉現在的使用者資料夾、把備份資料夾改回原名，再重新部署。
設定 repo 的本機副本在 `%USERPROFILE%\.na-plus`（Windows）／`~/.na-plus`（macOS），不用了可以直接刪。

## 檔案放在哪

安裝後有兩個地方：

| 位置 | 內容 |
|---|---|
| `~/.na-plus`（Windows：`%USERPROFILE%\.na-plus`） | 這個 repo 的本機副本。更新靠它，請不要刪 |
| RIME 使用者資料夾（Windows 預設 `%APPDATA%\Rime`、macOS `~/Library/Rime`） | 輸入法實際讀的檔案（由腳本從上面那份攤平複製過來）＋你自己的資料 |

使用者資料夾裡這些是**你自己的**，只留在你的電腦上，不在 repo 裡、更新時也不會被覆蓋：

| 檔案 | 內容 |
|---|---|
| `*.userdb/`、`sync/` | 打字詞頻（你的用字習慣） |
| `bopomo_onionplus_phrase.txt` | 自訂短語。輸入法裡打 `'/phrase` 開啟編輯，改完重新部署 |
| `na_style.custom.yaml`、`na_input.custom.yaml`、`na_menu.custom.yaml` | 你選的選項：候選窗長相／emoji 與釋義語言／選單裡的語言 |
| `weasel.custom.yaml`、`default.custom.yaml` | 小狼毫「輸入法設定」對話框選的配色與方案清單；也可以自己在裡面加設定（見下） |
| `installation.yaml`、`user.yaml`、`build/` | RIME 自己產生的機器狀態與編譯結果 |

其餘從 repo 複製過來的檔案（方案、詞典、lua、`na_*.yaml`、各方案的 `*.custom.yaml`）**每次更新都會被 repo 的版本蓋掉**，
要長期修改請改 repo（fork）裡的來源。

想自己微調候選窗或全域設定又不想 fork：寫在 `weasel.custom.yaml`／`default.custom.yaml` 裡 `__include` 那一行的**底下**，
會蓋過這套設定的值，更新也不會動它（`__include` 那一行請留著，那是把這套設定接進來的地方）：

```yaml
patch:
  __include: na_weasel:/patch
  "style/layout/max_width": 640     # 例：候選窗最寬放到 640
```

## 常用操作

完整說明在速查表：輸入法裡打 `'/h` 再按空白鍵（[cheatsheet.html](rime/core/cheatsheet.html)）。

| 功能 | 操作 |
|---|---|
| 選字 | `Shift+1`～`Shift+6`（候選標籤 ⇧1～⇧6） |
| 中英切換 | `Shift` 或 `Caps Lock` |
| 換下一個語言 | 單按**右 Shift**（注音 → 日文 → 韓文 → 英文 → 回到注音；正在組字時不切） |
| 方案選單（切語言、開關 emoji／簡體／釋義語言…） | `Ctrl+` `` ` `` 或 `F4` |
| 直接切方案 | `Ctrl+Shift+F1~F4`（Windows）／`Ctrl+Opt+1~4`（macOS） |
| 功能總選單 | 單獨打 `'/` —— 日期、計算機、開發工具、編碼…都有入口，不必背代碼 |
| 計算機 | `'/123+45*2` |
| emoji | `` ` `` 開頭 |
| 自訂短語 | 打你設定的編碼（例如 `email`）後按 `⇧1` |
| 速查表／選項／更新／編輯短語 | `'/h`／`'/setup`／`'/git`／`'/phrase` |

## Repo 結構

```
install.ps1 / install.sh    一行安裝的入口（Windows／macOS）
rime/                       會被裝進 RIME 使用者資料夾的全部內容，按功能分類
├─ core/                    全域設定：快捷鍵與方案清單、rime.lua、安裝選項預設值、速查表
├─ theme/                   候選窗配色與字型（小狼毫／鼠鬚管）
├─ bopomofo/                注音主方案、中文詞庫、語言模型、注音文、符號、倉頡反查
├─ japanese/                日文方案、詞庫、三語釋義詞典
├─ korean/                  韓文方案與詞庫
├─ english/                 英文方案與詞庫（含附釋義版）
├─ european/                拉丁／希臘／俄文
├─ fullshape/               全形
├─ lua/                     lua 外掛（'/ 多功能選單、選字鍵、釋義…）
└─ opencc/                  字集過濾與 emoji／符號標註對照表
scripts/                    套用（攤平複製）、更新、同步
tools/                      沙盒回歸測試、鍵位表產生器（開發用）
docs/                       架構、鍵位總表、踩過的坑
```

`lua/` 和 `opencc/` 安裝時保留資料夾，其他分類裡的檔案都會被攤平到使用者資料夾根目錄
（所以**不同分類之間檔名不能重複**，腳本會檢查）。

## 想自己改

- 要改什麼該動哪個檔：[AGENTS.md](AGENTS.md) 的對照表
- 架構：[docs/ARCHITECTURE.md](docs/ARCHITECTURE.md)｜鍵位與代碼總表：[docs/KEYMAP.md](docs/KEYMAP.md)｜踩過的坑：[docs/GOTCHAS.md](docs/GOTCHAS.md)
- 改完先在沙盒跑回歸測試（Windows、需要 PowerShell 7）：`pwsh tools\rime-test.ps1 -Sync -Mode basic`
- 套用到自己這台：`pwsh scripts\rime-update.ps1 -SkipPull`（Windows）／`bash scripts/rime-update.command --skip-pull`（macOS）
- **Fork 之後**想讓安裝指令裝你的版本：把指令裡的網址換成你的 repo，並設 `NA_REPO=https://github.com/<你>/<repo>.git`
  （或直接改 `install.ps1`／`install.sh` 開頭的預設值）
- `scripts/rime-sync.ps1`／`rime-sync.sh` 是給對 origin 有寫入權限的人用的（拉取 → 套用 → commit → push），
  用來在自己的多台電腦之間同步設定；一般使用者用 `'/git` 就夠了

## 來源與致謝

- **洋蔥注音**（[Onion Rime Files](https://github.com/oniondelta/Onion_Rime_Files)，oniondelta）：
  這套設定是從它出發的。`rime/` 底下各語言的方案檔、鍵位設計、碼表與增補詞庫，以及 `rime/lua/` 裡
  多數元件的原始版本都來自它；這裡在其上做了重整、刪減與改寫。
- 輸入法引擎：[RIME／中州韻](https://rime.im)、[librime-lua](https://github.com/hchunhui/librime-lua)
- 語言模型：[rime-octagram-data](https://github.com/lotem/rime-octagram-data)
- 候選字型：[jf open 粉圓](https://github.com/justfont/open-huninn-font)（justfont，SIL Open Font License 1.1）。字型檔不在這個 repo 裡，安裝時從它的官方發佈頁下載
- 日文釋義：[JMdict/EDICT](https://www.edrdg.org/jmdict/j_jmdict.html)（EDRDG，CC BY-SA 4.0）、
  [日本語 WordNet](http://compling.hss.ntu.edu.sg/wnja/)（NICT）、Chinese Wordnet（中央研究院）、
  [Chinese Open Wordnet](http://compling.hss.ntu.edu.sg/cow/)，經 [Open Multilingual Wordnet](https://github.com/omwn/omw-data) 對齊
- 英文釋義：[ECDICT](https://github.com/skywind3000/ECDICT)
- 中文詞庫：[sc-dictionary](https://github.com/samejack/sc-dictionary)（SJ Chou）等，詳見各詞典檔頭

各詞典與資料檔依其原始授權使用，來源與授權聲明保留在各檔案開頭。
