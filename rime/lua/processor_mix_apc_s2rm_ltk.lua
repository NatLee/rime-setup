--- @@ mix_apc_s2rm_ltk
--[[
注音主方案（bopomo_onionplus）的按鍵調度。名字是上游三個 processor 合併後的縮寫：
  apc  ascii_punct_change  英文標點模式下，Shift+, Shift+. 直接出半形 , .
  s2rm space → return      掛接語言（英／日／韓…）的段落按空白／Enter 時的上屏修正
  ltk  lua_tran_kp         '/ 計算機裡，小鍵盤可以輸入數字與運算符（另外 = 送出結果）
另外（不在縮寫裡）：方向鍵一個鍵只有一個意思（← → 翻頁、↑ ↓ 選字、Shift+← → 移游標），見 arrow_keys。

（'/ 指令的「選中即執行」不在這裡，在排在更前面的 processor_p_run_files.lua。
  舊版這裡還有一段 '/j<代碼> 的開檔邏輯，那個命名空間已經退役，連同程式一起移除。）
--]]

local key_util = require("p_components/p_key_util")

local kAccepted, kNoop = 1, 2

-- 「前綴掛接」的語言段落：tag → 該段落前綴在方案設定裡的路徑。
-- 順序即判斷的優先序。新增一種掛接語言，在這裡加一列即可。
local PREFIXED_SEGMENTS = {
  { "japan",           "japan/prefix" },
  { "cyr2",            "cyr2/prefix" },
  { "gr2",             "gr2/prefix" },
  { "fs2",             "fs2/prefix" },
  { "reverse2_lookup", "reverse2_lookup/prefix" },
  { "european",        "european/prefix" },
  { "korea",           "korea/prefix" },
  { "easy_en",         "easy_en/prefix" },
  { "emoji_series",    "emoji_series/prefix" },
}

-- 小鍵盤按鍵（KP_ 後面那段）→ 要送進輸入碼的字元
local KEYPAD = {
  ["0"] = "0", ["1"] = "1", ["2"] = "2", ["3"] = "3", ["4"] = "4",
  ["5"] = "5", ["6"] = "6", ["7"] = "7", ["8"] = "8", ["9"] = "9",
  Add = "+", Subtract = "-", Multiply = "*", Divide = "/", Decimal = ".",
}

-- 英文標點模式下，這兩個鍵直接出半形標點
local ASCII_PUNCT = { ["Shift+less"] = ",", ["Shift+greater"] = "." }

local function init(env)
  local config = env.engine.schema.config
  env.segment_prefix = {}
  for i, item in ipairs(PREFIXED_SEGMENTS) do
    env.segment_prefix[i] = { tag = item[1], prefix = config:get_string(item[2]) or "" }
  end
end

--- 目前段落若是前綴掛接的語言，回傳它的前綴；不是則回 nil。
local function prefix_of(seg, env)
  for _, item in ipairs(env.segment_prefix) do
    if seg:has_tag(item.tag) then return item.prefix end
  end
  return nil
end

--- '/ 計算機：小鍵盤輸入數字與運算符。
--- 只在「剛打完 '/（可帶負號、小數點）」或「已經是數字／算式」時才接手，
--- 否則小鍵盤照常給選字等其他用途。
--- 輸入停在「剛打完 '/（可帶負號、小數點）」、「已經是數字／算式」，還是都不是。
local function calc_state(c_input)
  local just_prefix = string.match(c_input, "'/[-]?[.]?$")
  local in_number = string.match(c_input, "'/[-]?[.]?%d+%.?%d*$")
                 or string.match(c_input, "'/[-.rq(]?[%d.]+[-+*/^asrvxqw()][-+*/^asrvxqw().%d]*$")
  return just_prefix, in_number
end

--- '/ 計算機：按 = 送出結果（第一個候選），跟一般計算機一樣。
--- 不攔的話 = 會被 key_binder 當成翻頁、或被 punctuator 接成全形＝，看起來就是「結束不了」。
--- 算式有錯（第一個候選是空字串）時吃掉這個鍵、什麼都不送，免得上屏一堆編碼。
local function equal_commit(context, seg, c_input, repr)
  if repr ~= "equal" and repr ~= "KP_Equal" then return kNoop end
  local _, in_number = calc_state(c_input)
  if not in_number then return kNoop end
  local cand = seg:get_candidate_at(0)
  if not cand or cand.text == "" then return kAccepted end
  seg.selected_index = 0
  context:confirm_current_selection()
  return kAccepted
end

local function keypad_input(context, c_input, repr)
  local ch = KEYPAD[string.match(repr, "^KP_([%d%a]+)$")]
  if not ch then return kNoop end

  local just_prefix, in_number = calc_state(c_input)
  if not just_prefix and not in_number then return kNoop end

  if string.match(ch, "[%d.-]") then        -- 數字、小數點、負號：任何時候都可以接
    context:push_input(ch)
    return kAccepted
  end
  if just_prefix then return kNoop end      -- 還沒有數字，+ * / 沒有意義
  if string.match(ch, "[+*/]") then
    context:push_input(ch)
    return kAccepted
  end
  return kNoop
end

-- ── 方向鍵：一個鍵只有一個意思 ──────────────────────────────────────────
--   ← →        翻頁
--   ↑ ↓        選候選（↓ 也是展開選單）
--   Shift+← →  移游標，一次一個音節；最左停在第一個音節後面、最右停在最後，不繞圈
--   Tab        選字時不做事
-- 為什麼要在這裡做：element_bopomo.yaml（上游）的 key_binder 讓同一個鍵在兩種狀態下意思不同 ——
-- 「選字中」（段落有 paging 標記）時 ← → 翻頁、↑ 往上選；否則 ← 移游標、↑ 左移一個注音 ——
-- 而 paging 標記按過 ↓ 就不會自己拿掉，所以一下子卡在「只能翻頁」、一下子卡在「只能移游標」。
-- 游標還會被移到最左邊（所有編碼前面，什麼都沒得轉換）或繞回最後；只打一個音時按 ← 則是跑進注音中間。
-- 這些鍵在 key_binder 之前就在這裡處理掉，key_binder 那幾條規則就碰不到了。原委見 docs/GOTCHAS.md。

-- 音節的切分點（輸入碼的位置）。游標在中間時，librime 只組到游標為止，後面的切分點拿不到，
-- 所以在游標還在最後時記下來（同一串輸入沿用）。
local function syllable_stops(env, context)
  local input = context.input
  local function current()
    local stops = {}
    for _, v in ipairs(context.composition:spans().vertices) do stops[#stops + 1] = v end
    if stops[#stops] ~= #input then stops[#stops + 1] = #input end
    return stops
  end
  if context.caret_pos == #input then
    env.stops_input, env.stops = input, current()
  end
  if env.stops_input == input then return env.stops end
  return current()
end

-- 已經選定的部分（選了前半段之後）的結尾：游標不可以退到這裡（含）之前
local function confirmed_end(context)
  local pos = 0
  for _, seg in ipairs(context.composition:toSegmentation():get_segments()) do
    if seg.status == "kSelected" or seg.status == "kConfirmed" then pos = seg._end end
  end
  return pos
end

local function move_caret(env, context, seg, dir)
  local caret, floor = context.caret_pos, confirmed_end(context)
  -- 前綴掛接的段落（3hello、6sakura…）：前綴本身不是可以停的位置，否則段落會被從前綴後面切開
  local prefix = prefix_of(seg, env)
  if prefix then floor = math.max(floor, seg._start + #prefix) end
  local target = nil
  for _, stop in ipairs(syllable_stops(env, context)) do
    if dir < 0 and stop > floor and stop < caret then target = stop end           -- 最靠近的前一個
    if dir > 0 and stop > caret and stop <= #context.input and not target then target = stop end
  end
  if target then context.caret_pos = target end
end

-- 回傳 kAccepted＝這個鍵在這裡處理完；nil＝交給後面
local function arrow_keys(env, context, seg, repr)
  if repr == "Shift+Left" then move_caret(env, context, seg, -1); return kAccepted end
  if repr == "Shift+Right" then move_caret(env, context, seg, 1); return kAccepted end
  local paging = seg:has_tag("paging")
  if repr == "Left" or repr == "Right" then
    local menu = seg.menu
    if not menu or menu:empty() then return kAccepted end
    local ps = env.engine.schema.page_size
    local start = key_util.page_base(seg, ps)
    local can = (repr == "Left" and start > 0) or (repr == "Right" and menu:prepare(start + ps + 1) > start + ps)
    if not can then return kAccepted end          -- 沒有那一頁：什麼都不做（不會變成移游標）
    -- 掛上 paging 讓 key_binder 的「paging 時 ← → ＝翻頁」接手。只在真的能翻時才掛：
    -- paging 也會讓空白鍵變成「上屏」，沒翻頁卻掛上的話，空白鍵就打不出一聲。
    if not paging then seg.tags = seg.tags + Set({ "paging" }) end
    return nil
  end
  if repr == "Up" then
    -- 選字中交給 key_binder／selector 往上選；還在第一個候選（沒有 paging）時不做事，不再拿來移游標
    if paging then return nil end
    return kAccepted
  end
  if repr == "Tab" and paging then return kAccepted end   -- 原本是「回到輸入列」，現在沒有那個狀態了
  return nil
end

local function processor(key, env)
  local engine = env.engine
  local context = engine.context
  if context:get_option("ascii_mode") then return kNoop end
  if not key_util.is_plain_press(key) then return kNoop end

  local repr = key:repr()

  -- ── 英文標點模式：Shift+, Shift+. 出半形 , . ──
  -- 要放在下面「沒在組字就略過」之前：沒在組字時也要能直接打出來。
  local punct = context:get_option("ascii_punct") and ASCII_PUNCT[repr]
  if punct then
    if context:is_composing() then
      engine:commit_text(context:get_commit_text() .. punct)
    else
      engine:commit_text(punct)
    end
    context:clear()
    return kAccepted
  end

  -- 空 composition 呼叫 back() 是未定義行為（會 core dumped），先擋掉
  local comp = context.composition
  if comp:empty() then return kNoop end
  if not context:is_composing() then return kNoop end
  local seg = comp:back()
  local arrow = arrow_keys(env, context, seg, repr)   -- 放在下面「不插手」之前：一般注音段落也要
  if arrow then return arrow end
  -- 一般注音／注音文的段落完全交給內建元件，這裡不插手
  if seg:has_tag("abc") or seg:has_tag("all_bpm") then return kNoop end

  local c_input = context.input
  local caret_pos = context.caret_pos

  -- ── 確認鍵（空白／Enter）：掛接段落的上屏修正 ──
  if key_util.is_confirm(repr) then
    if #c_input == caret_pos then
      -- 加這個限定是防止游標移到中間時不能翻頁選字
      if seg:has_tag("paging") then return kNoop end
      -- '/ 算式有錯（反白的候選是空字串）：不送出、也不清掉，留給使用者改；Esc 才取消。
      -- 以前會把整串算式默默丟掉，什麼都沒上屏 —— 看起來像按了沒反應、又找不回剛打的算式。
      if seg:has_tag("mf_translator") and select(2, calc_state(c_input)) then
        local cand = context:get_selected_candidate()
        if not cand or cand.text == "" then return kAccepted end
      end
      context:confirm_current_selection()   -- 用 confirm 而不是 commit_text：這樣詞頻才會被記住
      return kAccepted
    end

    -- 游標在編碼中間：上屏已選的部分，沒選到的編碼補回前綴重新輸入。
    -- 不補前綴的話，剩下的編碼會跳回主方案被當成注音。
    local prefix = prefix_of(seg, env)
    if prefix then
      local commit_text = context:get_commit_text()
      local cand = context:get_selected_candidate()
      engine:commit_text(string.sub(commit_text, 1, #commit_text + cand._end - caret_pos))
      -- 末尾還沒被選到的輸入碼長度
      local retain = #c_input - cand._end
      context.input = prefix .. string.sub(c_input, -retain)
      return kAccepted
    end
    return kNoop
  end

  -- ── '/ 計算機：= 送出結果、小鍵盤輸入 ──
  if seg:has_tag("mf_translator") then
    local r = equal_commit(context, seg, c_input, repr)
    if r ~= kNoop then return r end
    return keypad_input(context, c_input, repr)
  end

  return kNoop
end

return { init = init, func = processor }
