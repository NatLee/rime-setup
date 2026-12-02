--- @@ preedit_hint
--[[
編碼列提示：候選窗裡那一行編碼的小記號。兩個平台畫的東西不一樣。

macOS（鼠鬚管）：
  游標：游標移進編碼中間時，在游標位置畫「|」；游標在最後時不畫（打字時游標本來就在那裡）。
      ㄋ|ㄧˇ ㄏㄠˇ
  翻頁：候選不只一頁、游標在最後時，在編碼後面顯示頁碼，前後還有候選的那一邊加 ‹ ›。
      ㄋㄧˇ  1 ›        第一頁（後面還有）
      ㄋㄧˇ  ‹ 2 ›      中間的頁
      ㄋㄧˇ  ‹ 3        最後一頁
      （只有一頁：什麼都不顯示）
  翻頁提示是安裝選項（'/setup 的「翻頁提示」），可以關；游標一律照這樣畫。

Windows（小狼毫）：只畫頁碼，前後還有沒有交給小狼毫內建、可以點的 < >（編碼列右側，na_weasel.yaml）。
      ㄋㄧˇ‸ · 2                 < >
  游標不動：小狼毫的軟游標 ‸ 照舊（librime 把 prompt 接在 ‸ 後面，所以頁碼在 ‸ 之後）。
  開關：'/setup 的「翻頁提示」三選一 —— 開（頁碼＋< >）／只有 < >／關。

■ 為什麼要自己畫
  ‧ 游標：librime 內建的「軟游標」是在游標位置插一個 ‸（soft_cursor 選項，鼠鬚管在候選窗模式會打開）。
    ‸ 很小、又貼在注音旁邊，看起來像聲調或注音的一部分，而且游標在最後時也畫，等於每次打字都多一個怪符號。
  ‧ 翻頁：鼠鬚管內建的 show_paging 是兩個浮在候選窗「外面」左邊的三角形，還會把候選窗往右推
    「標籤字級 ×1.5」，跟游標對不齊；位置、形狀、顏色都沒有鍵可以調（原委見 docs/GOTCHAS.md「翻頁提示」）。
  ‧ 小狼毫的 < > 堪用，但它不顯示頁碼；頁碼只能從 prompt 加。
    頁碼和注音之間隔一個「 · 」，不然「ㄋㄧˇ2」看起來像編碼的一部分。

■ 為什麼長這樣（都用 CoreText 照實際字型畫出來比過）
  ‧ 游標用半形「|」：一看就是游標、不佔空間。│ ▏ ┊ 這類框線字元比較寬、留白多，像是編碼被拆開。
  ‧ 翻頁只能用文字（改的是編碼列），顏色就是編碼列的文字色：
    ◂▸◃▹、◀▶◁▷ 不在中文字型裡，各自掉到不同的後備字型，空心跟實心大小差一大截；▲▼△▽ 太重；
    ‹ ›＋頁碼跟文字同一套字形、線條輕，讀起來就是一般的分頁器。總頁數不顯示：要把整個候選清單算完，候選多時很慢。

■ 怎麼做到的
  不攔任何按鍵（func 永遠回 kNoop），兩個記號都放在最後一個段落的 segment.prompt：
  librime 組編碼列時，是把「軟游標＋prompt」一起插在游標位置（Composition::GetPreedit）。
  ‧ 游標：把 soft_cursor 關掉，不讓 librime 插 ‸，改在 prompt 最前面放「|」—— 位置就是游標的位置。
  ‧ 翻頁：接在 prompt 後面。prompt 可能本來就有內容（例如前綴掛接的「《日》▶」），所以每次先把自己上次加的拿掉。
    游標不在最後時不顯示翻頁（prompt 在游標位置，會把編碼切成兩半）。
    候選自己也可能在編碼列後面接一段（preedit 裡 \t 後面那段，例如英文方案的「（個排：字數）」），
    librime 把 prompt 插在那段前面、改不了，所以這時提示後面也空兩格：ab  1 ›  （個排：字數）
  ‧ 編碼列直接顯示在 App 裡（inline）時兩個都不畫，否則會出現在使用者的文件裡。怎麼知道：鼠鬚管每次
    建立 session、換方案時，把「是不是在候選窗裡顯示編碼」寫進 soft_cursor（true＝候選窗）。這裡記下那個值，
    再自己把 soft_cursor 關掉。鼠鬚管只在換方案時才設，之後不會再改回去。
    小狼毫也一樣用 soft_cursor 表示（＝not inline_preedit，含 app_options 對個別程式的設定），
    但它的 ‸ 照舊，所以不關、每次直接讀。
  ‧ 什麼時候重算：掛三個通知。
    update_notifier：組字、換候選、移游標之後；滑鼠點 < >／滾輪翻頁（RimeChangePage 呼叫 Context::Highlight）。
    select_notifier：只選了前半段（ㄋㄧˇㄏㄠˇ 先選「你」）時，引擎直接重新組字、不發 update。
    option_update_notifier：鼠鬚管設 soft_cursor 的那一刻（它是在處理完按鍵、讀編碼列之前設的）。
    引擎自己的處理先掛、先跑，所以輪到這裡時新的候選已經在了。
  ‧ ⚠ 鍵盤翻頁不發任何通知：librime 1.13 的 Selector（Page_Down、方向鍵…）是直接改 selected_index，
    不經 Context::Highlight（用沙盒記錄確認過：按 Page_Down 之後一次 update 都沒有）。
    所以小狼毫上這支也吃鍵：翻頁相關的鍵（NAV）在有候選時，先交給引擎從頭處理一次（engine:process_key，
    這時 env.busy 擋住自己，不會無限遞迴），處理完再重算，最後照引擎的結果回 accepted／rejected。
    這樣每個元件看到這個鍵的次數不變 —— 前提是這支掛在 processors 的「最前面」（在它之前的元件會被跑兩次）。
    key_binder 把 = - 之類轉成 Page_Down 時也是呼叫 engine:process_key，會再經過這裡一次，一樣處理得到。
    Mac 的鼠鬚管照理也有同樣的問題，但沒有上機驗證，先不動（Mac 上 func 仍然什麼都不做）。
  ‧ 要知道「還有沒有下一頁」只多準備一個候選（menu:prepare 到下一頁第一個），不會把整個清單翻完。

■ 翻頁提示的開關：預設值在 na_style.yaml 的 paging_hint（Windows 的頁碼另外再看 page_number）。
  方案設定讀不到 na_style（放進方案會讓「換主題」也重編所有方案，見 na_style.yaml 檔頭），所以
  squirrel.custom.yaml／na_weasel.yaml 把它們帶進前端設定的頂層 na_paging_hint／na_page_number，
  這裡從部署後的 build/squirrel.yaml／build/weasel.yaml 讀（同 processor_schema_cycle 讀 build/default.yaml 的做法）。
  讀不到就當成「開」。

■ 要掛在每一個選單方案的 engine/processors（跟 schema_cycle 同一批方案）的最前面（比 schema_cycle 還前面：
  翻頁鍵以外的鍵它一律放行，schema_cycle 照樣看得到右 Shift）。
--]]

local key_util = require("p_components/p_key_util")

local kRejected, kAccepted, kNoop = 0, 1, 2

-- 會讓 Selector 換頁的鍵（含小鍵盤）：Home Left Up Right Down Prior Next End
local NAV = {}
for code = 0xff50, 0xff57 do NAV[code] = true end
for code = 0xff95, 0xff9c do NAV[code] = true end

local CARET = "|"
local GAP = "  "          -- 編碼與翻頁提示之間
local PREV, NEXT = "‹ ", " ›"
local SEP = " · "         -- Windows：編碼（含小狼毫的 ‸）與頁碼之間

-- 上次可能加在後面的翻頁提示，拿掉時比對用（長的先比）。‹ › · 是多位元組字元，在 lua 的 pattern 裡照字面比對。
local OURS = {
  GAP .. PREV .. "%d+" .. NEXT .. GAP .. "$", GAP .. PREV .. "%d+" .. NEXT .. "$",
  GAP .. PREV .. "%d+" .. GAP .. "$",         GAP .. PREV .. "%d+$",
  GAP .. "%d+" .. NEXT .. GAP .. "$",         GAP .. "%d+" .. NEXT .. "$",
  SEP .. "%d+" .. GAP .. "$",                 SEP .. "%d+$",
}

local function strip_ours(s)
  if s:sub(1, #CARET) == CARET then s = s:sub(#CARET + 1) end
  for _, pat in ipairs(OURS) do
    local i = s:find(pat)
    if i then return s:sub(1, i - 1) end
  end
  return s
end

-- 翻頁提示的開關：build/<前端>.yaml 頂層的 na_paging_hint 與 na_page_number（讀不到＝開，跟 na_style.yaml 一致）
-- 小狼毫的頁碼要兩個都開：選「關」的人 page_number 可能還是預設的 true（舊版的選項檔沒有這個鍵）。
local function paging_enabled(frontend)
  local f = io.open(rime_api.get_user_data_dir() .. "/build/" .. frontend .. ".yaml", "r")
  if not f then return true end
  local hint, number = nil, nil
  for line in f:lines() do
    hint = hint or line:match("^na_paging_hint:%s*(%a+)")
    number = number or line:match("^na_page_number:%s*(%a+)")
    if hint and number then break end
  end
  f:close()
  if frontend == "weasel" then return hint ~= "false" and number ~= "false" end
  return hint ~= "false"
end

local function paging_hint(env, ctx, seg)
  local menu = seg.menu
  if not env.paging or not menu or menu:empty() then return "" end
  local ps = env.page_size
  local start = key_util.page_base(seg, ps)   -- 當頁第一列的序號（跟其他 processor 用同一個算法）
  local page = math.floor(start / ps)
  local has_prev = page > 0
  local has_next = menu:prepare(start + ps + 1) > start + ps
  if not has_prev and not has_next then return "" end
  local hint
  if env.weasel then
    hint = SEP .. tostring(page + 1)            -- 前後還有沒有：小狼毫的 < > 會畫
  else
    hint = GAP .. (has_prev and PREV or "") .. tostring(page + 1) .. (has_next and NEXT or "")
  end
  local cand = ctx:get_selected_candidate()
  if cand and cand.preedit:find("\t", 1, true) then hint = hint .. GAP end
  return hint
end

local function update(env, ctx)
  local comp = ctx.composition
  if comp:empty() then return end
  local seg = comp:back()
  local base = strip_ours(seg.prompt or "")
  local want = base
  -- 小狼毫：soft_cursor 不歸這裡管，每次直接讀（true＝編碼列在候選窗裡）
  if env.weasel then env.panel = ctx:get_option("soft_cursor") end
  if env.panel then
    if ctx.caret_pos < #ctx.input then
      if not env.weasel then want = CARET .. base end   -- 小狼毫的游標是它自己的 ‸
    else
      want = base .. paging_hint(env, ctx, seg)
    end
  end
  if seg.prompt ~= want then seg.prompt = want end
end

-- 鼠鬚管設了 soft_cursor：記下「是不是候選窗模式」，再把它關掉（游標改由這裡畫）
local function take_over_soft_cursor(env, ctx)
  local on = ctx:get_option("soft_cursor")
  env.panel = on
  if on then
    env.writing = true
    ctx:set_option("soft_cursor", false)
    env.writing = false
  end
end

local function init(env)
  local ok, dist = pcall(function() return rime_api.get_distribution_code_name() end)
  if not ok or (dist ~= "Squirrel" and dist ~= "Weasel") then return end
  env.weasel = dist == "Weasel"
  env.paging = paging_enabled(env.weasel and "weasel" or "squirrel")
  -- 小狼毫只畫頁碼：關掉時什麼都不用掛
  if env.weasel and not env.paging then return end
  local ps = env.engine.schema.page_size
  env.page_size = (ps and ps > 0) and ps or 5
  local ctx = env.engine.context
  env.panel = false
  if not env.weasel then take_over_soft_cursor(env, ctx) end
  local on_change = function(c) update(env, c) end
  env.conns = {
    ctx.update_notifier:connect(on_change),
    ctx.select_notifier:connect(on_change),
    ctx.option_update_notifier:connect(function(c, name)
      if name ~= "soft_cursor" or env.writing then return end
      if not env.weasel then take_over_soft_cursor(env, c) end
      update(env, c)
    end),
  }
end

-- 小狼毫：鍵盤翻頁後重算頁碼（原因見檔頭「鍵盤翻頁不發任何通知」）。Mac、或頁碼關掉時（env.conns 是 nil）什麼都不做。
local function func(key, env)
  if not env.weasel or not env.conns or env.busy then return kNoop end
  if key:release() or not NAV[key.keycode] then return kNoop end
  local ctx = env.engine.context
  if not ctx:has_menu() then return kNoop end
  env.busy = true
  local ok, handled = pcall(function() return env.engine:process_key(key) end)
  env.busy = false
  -- 呼叫本身失敗（librime-lua 太舊沒有 process_key）＝引擎還沒處理過這個鍵，照常放行
  if not ok then return kNoop end
  update(env, ctx)
  return handled and kAccepted or kRejected
end

local function fini(env)
  for _, c in ipairs(env.conns or {}) do c:disconnect() end
  env.conns = nil
end

return { init = init, func = func, fini = fini }
