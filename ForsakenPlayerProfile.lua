local P, R = game:GetService("Players"), game:GetService("ReplicatedStorage")
local L = require(R.Modules.Utilities.Util)
local lp = P.LocalPlayer
local main = lp:WaitForChild("PlayerGui"):WaitForChild("MainUI")

local FIT_W, FIT_H = 862.5, 523.04
local FIT_SIDE_GAP = 0.3543
do
    local profMod = R.Modules:FindFirstChild("Utilities")
    profMod = profMod and profMod:FindFirstChild("PlayerList")
    profMod = profMod and profMod:FindFirstChild("Profile")
    local tpl = profMod and profMod:FindFirstChild("PlayerInfo")
    if tpl then
        if not getgenv().__PI_TPL_ORIG_SIZE then
            getgenv().__PI_TPL_ORIG_SIZE = tpl.Size
        end
        tpl.Size = UDim2.new(0, FIT_W, 0, FIT_H)
        local sf = tpl:FindFirstChild("SideFrame")
        local sbg = sf and sf:FindFirstChild("Background")
        local sol = sbg and sbg:FindFirstChild("Outline")
        if sol and sol:IsA("ImageLabel") and sol.ScaleType == Enum.ScaleType.Slice then
            sol.SliceCenter = Rect.new(16, 16, 397, 846)
        end
    end
end

local MARKER = "PI_V2_MARKER"
local GEN = (getgenv().__PI_GEN or 0) + 1
getgenv().__PI_GEN = GEN
local function isStale() return (getgenv().__PI_GEN or 0) ~= GEN end

if getgenv().__PI_CONN then
    pcall(function() getgenv().__PI_CONN:Disable() end)
    pcall(function() getgenv().__PI_CONN:Disconnect() end)
    getgenv().__PI_CONN = nil
end

do
    getgenv().__PI_NAME_CACHE = nil
    local reg = getgenv().__PI_FIT_REG
    if type(reg) == "table" then
        for _, conns in pairs(reg) do
            for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
        end
        getgenv().__PI_FIT_REG = nil
    end
    local lreg = getgenv().__PI_LIVE_REG
    if type(lreg) == "table" then
        for _, conns in pairs(lreg) do
            for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
        end
        getgenv().__PI_LIVE_REG = nil
    end
    local c0 = getgenv().__PI_FIT_CONN
    if c0 then
        pcall(function() c0:Disconnect() end)
        getgenv().__PI_FIT_CONN = nil
    end
    getgenv().__PI_FADERS = nil
end

local function hasMarker(fn, depth, seen)
    if depth > 4 or type(fn) ~= "function" then return false end
    if seen[fn] then return false end
    seen[fn] = true
    local ok, ups = pcall(debug.getupvalues, fn)
    if not ok or type(ups) ~= "table" then return false end
    for _, v in pairs(ups) do
        if type(v) == "string" then
            if v:find(MARKER, 1, true) then
                return true
            end
        elseif type(v) == "table" then
            for _, vv in pairs(v) do
                if type(vv) == "string" then
                    if vv:find(MARKER, 1, true) then
                        return true
                    end
                end
            end
        elseif type(v) == "function" then
            if hasMarker(v, depth + 1, seen) then return true end
        end
    end
    return false
end

if type(getconnections) == "function" then
    local ok, conns = pcall(getconnections, main.ChildAdded)
    if ok and type(conns) == "table" then
        for _, c in ipairs(conns) do
            if c.Function and hasMarker(c.Function, 0, {}) then
                pcall(function() c:Disable() end)
                pcall(function() c:Disconnect() end)
            end
        end
    end
end

local LT_MAP = getgenv().__PI_LT_MAP
if not LT_MAP then
    LT_MAP = {}
    local okScan, errScan = pcall(function()
        for _, d in ipairs(game:GetDescendants()) do
            if d:IsA("LocalizationTable") then
                local ok, entries = pcall(function() return d:GetEntries() end)
                if ok and entries then
                    for _, e in ipairs(entries) do
                        local src = tostring(e.Source or "")
                        local v = e.Values
                        local zh = v and (v["zh-cn"] or v["zh-hans"] or v["zh"] or v["zh-CN"])
                        if zh and src ~= "" and not LT_MAP[src] then
                            LT_MAP[src] = zh
                        end
                    end
                end
            end
        end
    end)
    if not okScan then
        warn("[玩家信息] LT 扫描失败: " .. tostring(errScan))
    end
    getgenv().__PI_LT_MAP = LT_MAP
end

local MANUAL = {
    ["Slasher"] = "斩首者", ["c00lkidd"] = "c00lkidd", ["TwoTime"] = "两次",
    ["Guest1337"] = "访客1337", ["Shedletsky"] = "谢德列茨基", ["Noob"] = "Noob",
    ["Elliot"] = "埃利奥特", ["Sixer"] = "访客666", ["007n7"] = "007n7",
    ["1x1x1x1"] = "1x1x1x1", ["Builderman"] = "建造者", ["Chance"] = "机会",
    ["Dusekkar"] = "杜塞卡尔", ["Helperbot"] = "助手机器人", ["JaneDoe"] = "简·多",
    ["JohnDoe"] = "约翰·多", ["Noli"] = "诺利", ["Nosferatu"] = "德古拉",
    ["Azure"] = "蔚蓝", ["Veeronica"] = "维罗妮卡", ["Taph"] = "塔普",
    ["1xFunny"] = "被毒害的", ["Doombringer"] = "末日使者", ["Swordsmaster"] = "剑术大师",
    ["JohnDoeFunny"] = "腐化者", ["ShedletskyFunny"] = "剑术大师",
    ["JaneDoeMasked"] = "简·多（面具）", ["ShedletskyMasked"] = "谢德列茨基（面具）",
    ["1x1x1x1Masked"] = "1x1x1x1（面具）", ["NoliMasked"] = "诺利（面具）",
    ["SixerMasked"] = "访客666（面具）", ["SlasherMasked"] = "斩首者（面具）",
    ["SlasherSwift"] = "斩首者（迅捷）", ["c00lkiddMasked"] = "c00lkidd（面具）",
    ["c00lkiddFunny"] = "c00lkidd（异色）", ["1x2"] = "1x2",
    ["!1x2"] = "1x2",
    ["!Fog"] = "迷雾",
    ["!JohnDoe_MARCH"] = "约翰·多 3月18日",
    ["!Slasher_FRIDAY"] = "13号星期五 斩首者",
    ["!Stalker (mike)"] = "跟踪者",
    ["!c00lkiddOVERHAUL"] = "c00lkidd IRIS",
    ["#Nosferatwo"] = "德古拉（旧）",
    ["Jane Doe"] = "简·多", ["John Doe"] = "约翰·多", ["Guest 1337"] = "访客1337",
    ["Guest 666"] = "访客666", ["Two Time"] = "两次",
    ["Shedletsky (Mask)"] = "谢德列茨基（面具）",
    ["Jane Doe (Mask)"] = "简·多（面具）",
    ["1x1x1x1 (Mask)"] = "1x1x1x1（面具）",
    ["Noli (Mask)"] = "诺利（面具）",
    ["Guest 666 (Mask)"] = "访客666（面具）",
    ["Slasher (Mask)"] = "斩首者（面具）",
    ["Slasher (Swift)"] = "斩首者（迅捷）",
    ["c00lkidd (Mask)"] = "c00lkidd（面具）",
    ["The Fog"] = "迷雾", ["The Stalker"] = "跟踪者",
    ["BRIMSTONE"] = "硫磺", ["Cat"] = "猫", ["Horse"] = "马", ["Jason"] = "杰森",
    ["Sukuna"] = "莎库纳", ["c00lkiddIRIS"] = "c00lkidd IRIS",
    ["Friday The 13th Slasher"] = "13号星期五 斩首者",
    ["John Doe March 18th"] = "约翰·多 3月18日",
    ["Nosferatu but old"] = "德古拉（旧）",
    ["Noli Racing"] = "诺利赛车", ["Sixer Hunt"] = "六号手狩猎",
    ["SWAT Officer"] = "特警队员", ["Martial Artist"] = "武术家",
    ["Noob: The World"] = "Noob：世界", ["The Poisoned"] = "被毒害的",
    ["The Corrupt"] = "腐化者",
}

local EVENT_NAMES = {
    ["2026_WORKSHOP"] = "2026 幽灵特快",
    ["2026_FORSAKENWEEN"] = "2026 万圣节",
}

local FIELD_NAMES = {
    Toys = "拐杖糖",
    Tickets = "黄金门票",
    SnowmanClaimedAt = "雪人奖励",
    Candy = "糖果", Coins = "硬币", Gifts = "礼物", Presents = "礼物",
    Tokens = "代币", Wraps = "包装纸", GoldenCandyRounds = "糖果数",
    Points = "积分", Keys = "钥匙", Ornaments = "装饰", Lights = "灯",
}

local FIELD_HINTS = {
    ["2026_WORKSHOP"] = {
        SnowmanClaimedAt = "每日雪人奖励（时间戳）",
    },
}

local function zhName(key)
    local cache = getgenv().__PI_NAME_CACHE
    if not cache then
        cache = {}
        getgenv().__PI_NAME_CACHE = cache
    end
    if cache[key] then return cache[key] end

    local dn
    for _, tag in ipairs({"Killers", "Survivors"}) do
        local f = R.Assets:FindFirstChild(tag)
        local c = f and f:FindFirstChild(key)
        local cfg = c and c:FindFirstChild("Config")
        if cfg and cfg:IsA("ModuleScript") then
            local ok, m = pcall(require, cfg)
            if ok and type(m) == "table" and m.DisplayName then
                dn = m.DisplayName
                break
            end
        end
    end
    local result = dn or key
    for _, cand in ipairs({key, dn}) do
        if cand then
            if MANUAL[cand] then result = MANUAL[cand] break end
            if LT_MAP[cand] then result = LT_MAP[cand] break end
        end
    end
    cache[key] = result
    return result
end

local QUEST_ZH = {
    ["A World's Protector"] = "世界的守护者",
    ["Deal Damage using your Sentry"] = "用哨兵造成伤害",
    ["Hit the Killer using Sacrificial Dagger"] = "用献祭匕首击中杀手",
    ["Slasher (Wait...)"] = "斩首者（等等……）",
    ["Stay in Chase"] = "保持追逐",
    ["Sugar Rush"] = "糖分冲刺",
    ["Surprise from the Undead"] = "亡者的惊喜",
    ["Thawmaturgy"] = "融冻术",
    ["Use Raging Pace"] = "使用狂暴步伐",
    ["Use Slateskin"] = "使用石板之皮",
    ["Use c00lgui"] = "使用 c00lgui",
    ["You can run but you can't..."] = "你能逃，但逃不掉……",
    ["As Helperbot, complete Objectives 6 times"] = "作为助手机器人，完成目标 6 次",
    ["As Noob, eat Ghostburger while your aura is revealed, 2 times"] = "作为 Noob，在灵气暴露时吃幽灵汉堡 2 次",
    ["As Shedletsky, stun the Killer 5 times while they chase someone else"] = "作为谢德列茨基，在杀手追逐他人时击晕杀手 5 次",
    ["As any Killer, spend 200s in a chase"] = "作为任意杀手，在追逐中累计 200 秒",
    ["Collect 3 folders for Jane as a Survivor"] = "作为幸存者，为简·多收集 3 个文件夹",
    ["As Nosferatu, hit a different survivor within 10s of a Hunter's Feast hit, 3 times"] = "作为德古拉，在猎手盛宴命中后 10 秒内击中不同的幸存者 3 次",
}

local SETTING_ZH = {
    FieldOfView = "视野范围", SkipIntros = "跳过开场", AFK = "挂机模式",
    VIPTitleEnabled = "VIP 称号", MaliceDisabled = "关闭恶意值", AltHighlights = "副技能高亮",
    RankTitleEnabled = "等级称号", LargeKillerTransparent = "大型杀手透明化",
    SkipLMSEffect = "跳过 LMS 效果", SpectreSky = "幽灵天空",
    ConsoleMinigameSensitivity = "主机小游戏灵敏度", NewConsoleMinigame = "全新控制台小游戏",
    NewConsoleEmoteWheel = "全新主机表情轮盘", MobileToggleCharge = "移动端蓄力切换",
    ProjectileShiftlock = "弹道锁定视角", DisableMonetizationInLobby = "关闭大厅付费功能",
    SkipTitle = "跳过标题", DisableAuras = "关闭光环", Brightness = "亮度",
    Contrast = "对比度", Saturation = "饱和度", Exposure = "曝光",
    BloodhookKeysVisuals = "血钩按键显示", TwoTimeLungeIndicator = "两次突进指示",
    SpecialKillerProperties = "杀手特殊属性", DeathSequence = "死亡演出",
    AutoDeathChoice = "自动死亡选择", DisableAutoAim = "关闭自动瞄准",
    MusicVolume = "音乐音量", EmoteVolume = "表情动作音量", SFXVolume = "音效音量",
    VoicelineVolume = "语音音量", AmbienceVolume = "环境音量", HearChaseInSpectate = "观战时听追逐音乐",
    ResumeKillerChaseMusic = "恢复杀手追逐音乐", MuteGenerators = "静音发电机",
    ChaseResumeTime = "追逐音乐恢复时间", DisableCountdownTheme = "关闭倒计时主题曲",
    ContinuousChaseTheme = "连续追逐主题曲", DisableVoiceFilters = "关闭语音滤镜",
    GeneratorVolume = "发电机音量", BattlepassMusicVolume = "通行证音乐音量",
    BattlepassSFXVolume = "通行证音效音量",
    EpilepsyMode = "癫痫模式", SensitiveMusicMode = "音乐敏感模式",
    SensitiveSFXMode = "音效敏感模式", HeartbeatVisual = "心跳视觉",
    HeartbeatSound = "心跳音效", LowDetailMode = "低细节模式",
    ColorblindFilter = "色盲滤镜", SoundIndicators = "声音指示器",
    SoundIndicatorBrightness = "声音指示器亮度", SeeThroughAccessories = "透视配饰",
    SeeThroughAccessoriesAmount = "透视配饰程度", GhostEffects = "幽灵特效",
    Haptics = "震动反馈", HapticsCombat = "战斗震动", HapticsEvents = "事件震动",
    HapticsHeartbeat = "心跳震动", HapticsStrength = "震动强度",
    HapticsUIClick = "UI 点击震动", HapticsSimple = "简化震动",
    DynamicCamSway = "动态镜头摇摆", ScreenDesaturation = "屏幕去色",
    HitboxEffectsEnabled = "碰撞箱特效", NametagDisplayType = "名牌显示类型",
    NametagTitle1 = "名牌第一行", NametagTitle2 = "名牌第二行", NametagTitle3 = "名牌第三行",
    NametagsEnabled = "显示名牌", ScreenShakeOnLow = "低血量屏幕震动",
    ScreenShakeEnabled = "屏幕震动", InjuredVignette = "受伤暗角",
    SurvivorInfoDisplayType = "幸存者信息显示方式", SurvivorInfoEnabled = "显示幸存者信息",
    HitsoundsEnabled = "命中音效", HitsoundID = "命中音效 ID",
    HitmarkersEnabled = "命中标记", AccumulatedHitmarkers = "累计命中标记",
    EXPCashNotifsDisabled = "关闭经验/现金提示", NametagDistance = "名牌显示距离",
    CrosshairEnabled = "准星", CrosshairID = "准星 ID", KillsoundID = "击杀音效 ID",
    DisplayExtraLevel = "显示额外等级", NametagHealthType = "名牌生命显示",
    CenterStaminaCounter = "居中体力计数", MapHeader = "地图标题",
    VoiceType = "语音类型", ChaseEffects = "追逐特效",
    StaminaCenterSize = "居中体力尺寸", GeneratorUISize = "发电机 UI 尺寸",
    DeathScreenEnabled = "死亡界面", UIScale = "界面缩放",
    StaminaCountByOne = "体力按 1 计数", KillerSurvivorHealth = "杀手/幸存者生命",
    LexMode = "Lex 模式", CenterHealthCounter = "居中生命计数",
    HealthCenterSize = "居中生命尺寸", InventorySkinRenders = "背包皮肤预览",
    ShowPing = "显示延迟", PlayerInfoLayout = "玩家信息布局", PlayerListStyle = "玩家列表样式",
    DebugMode = "调试模式", ShowHitboxes = "显示碰撞箱",
    ShowPlayerHitboxes = "显示玩家碰撞箱", RagdollSillies = "布娃娃趣味",
    NoHeadMovement = "无头部动作",
    RagdollLimit = "布娃娃数量限制", VFXEnabled = "特效开关",
    SmartCacheEnabled = "智能缓存", SmartCacheTime = "智能缓存时间",
    PreloadAllEnabled = "预加载全部",
    EmoteSFXDisabled = "关闭表情音效", EmoteVFXDisabled = "关闭表情特效",
    EmoteCameraSubject = "表情镜头对象", PlayerEmotesAffected = "影响其他玩家表情",
    EmoteHandsDisabled = "关闭表情手部动作", EmoteSyncing = "表情同步",
    HidePlaytime = "隐藏游戏时长", HideKillerWins = "隐藏杀手胜场",
    HideSurvivorWins = "隐藏幸存者胜场", HideSurvivorLevel = "隐藏幸存者等级",
    HideKillerLevel = "隐藏杀手等级",
    MainAbility = "主技能", AltAbility1 = "副技能 1", AltAbility2 = "副技能 2",
    AltAbility3 = "副技能 3", AltAbility4 = "副技能 4", AltAbility5 = "副技能 5",
    Sprinting = "冲刺", Interact = "互动", Emote = "表情",
    ShiftLock = "锁定视角", SpectateNext = "观战下一个",
    SpectatePrevious = "观战上一个", ZoomToggle = "缩放切换", DropItem = "丢弃物品",
}

local SETTING_VALUE_ZH = {
    ["Off"] = "关闭", ["On"] = "开启", ["Default"] = "默认",
    ["Distance Dependent"] = "取决于距离", ["On Hover"] = "鼠标悬停时",
    ["Stacked"] = "堆叠", ["Health"] = "生命值", ["Username"] = "用户名",
    ["Survivor Name"] = "幸存者名称", ["Letters"] = "字母",
    ["Head"] = "头部", ["None"] = "无", ["Always"] = "始终", ["Never"] = "从不",
    ["Low"] = "低", ["Medium"] = "中", ["High"] = "高",
    ["PC"] = "电脑", ["Mobile"] = "手机", ["Console"] = "主机", ["Tablet"] = "平板",
    ["MouseLeftButton"] = "鼠标左键", ["MouseRightButton"] = "鼠标右键",
    ["LeftShift"] = "左 Shift", ["RightShift"] = "右 Shift", ["LeftControl"] = "左 Ctrl",
    ["Space"] = "空格", ["ButtonA"] = "A 键", ["ButtonB"] = "B 键",
    ["ButtonX"] = "X 键", ["ButtonY"] = "Y 键", ["ButtonL1"] = "L1 键",
    ["ButtonL2"] = "L2 键", ["ButtonR1"] = "R1 键", ["ButtonR2"] = "R2 键",
    ["ButtonL3"] = "L3 键", ["ButtonR3"] = "R3 键", ["DpadLeft"] = "十字键左",
    ["DpadRight"] = "十字键右", ["DpadUp"] = "十字键上", ["DpadDown"] = "十字键下",
    ["Select"] = "选择键", ["Start"] = "开始键",
    ["DPadDown"] = "十字键下", ["DPadUp"] = "十字键上", ["DPadLeft"] = "十字键左", ["DPadRight"] = "十字键右",
    ["Backspace"] = "退格键", ["Escape"] = "Esc 键", ["Tab"] = "Tab 键",
    ["MouseButton2"] = "鼠标侧键", ["MiddleButton"] = "鼠标中键",
    ["MouseButton1"] = "鼠标左键", ["MouseButton3"] = "鼠标侧键",
}

local function settingZh(key)
    return SETTING_ZH[key] or key
end

local function settingValueZh(v)
    if type(v) == "boolean" then return v and "开启" or "关闭" end
    if type(v) == "number" then
        if v == math.floor(v) then return tostring(math.floor(v)) end
        return string.format("%.2f", v)
    end
    local s = tostring(v)
    return SETTING_VALUE_ZH[s] or s
end

local function stripTags(s)
    return (tostring(s):gsub("<[^>]->", ""))
end

local function escPat(s)
    return (s:gsub("([%(%)%.%%%+%-%*%?%[%]%^%$])", "%%%1"))
end

local QUEST_PATS = getgenv().__PI_QUEST_PATS_V2
if not QUEST_PATS then
    QUEST_PATS = {}
    for src, zh in pairs(LT_MAP) do
        if src:find("{number", 1, true) then
            local plain = stripTags(src):gsub("%s+", " "):gsub("^%s+", ""):gsub("%s+$", ""):lower()
            local out = {}
            local pos = 1
            while true do
                local s, e = plain:find("{number%d+}", pos)
                if not s then
                    out[#out + 1] = escPat(plain:sub(pos))
                    break
                end
                out[#out + 1] = escPat(plain:sub(pos, s - 1)) .. "(%d+)"
                pos = e + 1
            end
            QUEST_PATS[#QUEST_PATS + 1] = {
                pat = "^" .. table.concat(out) .. "%.?$",
                zh = zh,
            }
        end
    end
    getgenv().__PI_QUEST_PATS_V2 = QUEST_PATS
end

local function questZh(text)
    local plain = stripTags(text):gsub("%s+", " "):gsub("^%s+", ""):gsub("%s+$", "")
    if plain == "" then return plain end
    local manual = QUEST_ZH[plain]
    if manual then return manual end
    local direct = LT_MAP[plain]
    if direct then return stripTags(direct) end
    local lower = plain:lower()
    for _, e in ipairs(QUEST_PATS) do
        local caps = { lower:match(e.pat) }
        if #caps > 0 then
            local i = 0
            return stripTags((e.zh:gsub("{number%d+}", function()
                i = i + 1
                return tostring(caps[i] or "")
            end)))
        end
    end
    return plain
end

local function I(c, p, t)
    local o = Instance.new(c)
    for k, v in pairs(p) do o[k] = v end
    o.Parent = t
    return o
end

local function V(o, k)
    if k == nil then
        local ok, val = pcall(function() return o and o.Value end)
        return ok and val or nil
    end
    local x = o and o:FindFirstChild(k)
    local ok, val = pcall(function() return x and x.Value end)
    return ok and val or nil
end

local function n(x)
    return type(x) == "number" and tostring(math.floor(x)) or "N/A"
end

local function T(s)
    s = math.floor(s or 0)
    return ("%dd %dh %dm %ds"):format(s // 86400, s % 86400 // 3600, s % 3600 // 60, s % 60)
end

local function lv(x)
    local ok, a, b, c = pcall(L.CalculateLevelFromEXP, L, math.max(x or 0, 0))
    if ok then return a, b, c end
    return 1, 0, 100
end

local ACCENT = Color3.fromRGB(255, 190, 90)
local TEXT   = Color3.fromRGB(232, 232, 238)

local TextService = game:GetService("TextService")
local RunService = game:GetService("RunService")
local MEASURE_CACHE = getgenv().__PI_MEASURE_CACHE
if not MEASURE_CACHE then MEASURE_CACHE = {}; getgenv().__PI_MEASURE_CACHE = MEASURE_CACHE end
local function measure(text, size, font)
    local key = tostring(size) .. "|" .. tostring(font and font.Name or "Gotham") .. "|" .. text
    local c = MEASURE_CACHE[key]
    if c then return c end
    local ok, v = pcall(TextService.GetTextSize, TextService, text, size, font or Enum.Font.Gotham, Vector2.new(10000, 10000))
    local w = ok and v.X or (#text * size * 0.6)
    MEASURE_CACHE[key] = w
    return w
end

local SECTION_SIDE = "L"
do
    local C = getgenv().__PI_COLLAPSE
    if type(C) == "table" then
        for k in pairs(C) do
            if type(k) == "string" and not k:find(":", 1, true) then C[k] = nil end
        end
    end
end
local SECTION_LIST = nil
local SECTION_ONBUILT = nil

local function beginSections(side)
    SECTION_SIDE = side or "L"
    SECTION_LIST = {}
    return SECTION_LIST
end

local function finishSections()
    local C = getgenv().__PI_COLLAPSE
    if type(C) ~= "table" then C = {}; getgenv().__PI_COLLAPSE = C end
    for _, it in ipairs(SECTION_LIST or {}) do
        local want = C[it.key]
        if want == nil then want = it.defaultCollapsed end
        it.collapse(want)
    end
    SECTION_LIST = nil
end

local function ancestorScale(obj)
    local s = 1
    local n = obj
    while n do
        if n:IsA("GuiObject") then
            for _, c in ipairs(n:GetChildren()) do
                if c:IsA("UIScale") and c.Scale > 0 then
                    s = s * c.Scale
                end
            end
        end
        n = n.Parent
    end
    return s
end

local function bindCanvas(scroll, layout)
    local ready = false
    local function sync()
        if not ready then return end
        local k = ancestorScale(scroll)
        if k <= 0.01 then k = 1 end
        local h = math.ceil(layout.AbsoluteContentSize.Y / k)
        if h < 1 then h = 1 end
        if math.abs(scroll.CanvasSize.Y.Offset - h) > 0.5 then
            scroll.CanvasSize = UDim2.new(0, 0, 0, h)
        end
    end
    layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(sync)
    task.spawn(function()
        RunService.Heartbeat:Wait()
        RunService.Heartbeat:Wait()
        ready = true
        sync()
    end)
end

local function makeSection(parent, title, order, builder)
    local sec = Instance.new("Frame")
    sec.BackgroundTransparency = 1
    sec.BorderSizePixel = 0
    sec.Size = UDim2.new(1, 0, 0, 0)
    sec.AutomaticSize = Enum.AutomaticSize.Y
    sec.LayoutOrder = order
    sec.Parent = parent

    local outer = Instance.new("UIListLayout")
    outer.Padding = UDim.new(0, 3)
    outer.SortOrder = Enum.SortOrder.LayoutOrder
    outer.Parent = sec

    local head = Instance.new("TextButton")
    head.BackgroundTransparency = 1
    head.AutoButtonColor = false
    head.Size = UDim2.new(1, 0, 0, 0)
    head.AutomaticSize = Enum.AutomaticSize.Y
    head.Font = Enum.Font.GothamBold
    head.TextSize = 22
    head.TextColor3 = ACCENT
    head.TextXAlignment = Enum.TextXAlignment.Left
    head.LayoutOrder = 1
    head.Text = "◆ " .. title
    head.Parent = sec

    local body = Instance.new("Frame")
    body.Name = "Body"
    body.BackgroundTransparency = 1
    body.BorderSizePixel = 0
    body.Size = UDim2.new(1, 0, 0, 0)
    body.AutomaticSize = Enum.AutomaticSize.Y
    body.LayoutOrder = 2
    body.Parent = sec

    local lay = Instance.new("UIListLayout")
    lay.Padding = UDim.new(0, 3)
    lay.SortOrder = Enum.SortOrder.LayoutOrder
    lay.Parent = body

    local rowCount = 0
    local lineCount = 0
    local collapsed = false
    local key = tostring(title):gsub("（%d+）$", "")
    local collapseKey = SECTION_SIDE .. ":" .. key
    local defaultCollapsed = false
    if SECTION_SIDE == "R" then
        defaultCollapsed = true
    elseif key ~= "账户" then
        defaultCollapsed = true
    end

    local function paintHead()
        head.Text = "◆ " .. title .. (collapsed and "  ＋" or "  －")
    end
    local ensureBuilt
    local function setCollapsed(v)
        collapsed = v and true or false
        if not collapsed and ensureBuilt then ensureBuilt() end
        body.Visible = not collapsed
        paintHead()
    end
    paintHead()

    local lastClick = 0
    head.MouseButton1Click:Connect(function()
        local now = os.clock()
        if now - lastClick < 0.12 then return end
        lastClick = now
        setCollapsed(body.Visible)
        local C = getgenv().__PI_COLLAPSE
        if type(C) ~= "table" then C = {}; getgenv().__PI_COLLAPSE = C end
        C[collapseKey] = collapsed
    end)
    if SECTION_LIST then
        SECTION_LIST[#SECTION_LIST + 1] = {
            rows = function() return lineCount end,
            collapse = setCollapsed,
            key = collapseKey,
            defaultCollapsed = defaultCollapsed,
        }
    end

    local lastKind, lastLabel, lastColor = nil, nil, nil
    local function addRow(text, color, sub)
        lineCount = lineCount + 1
        if sub then
            rowCount = rowCount + 1
            local l = Instance.new("TextLabel")
            l.BackgroundTransparency = 1
            l.Size = UDim2.new(1, -10, 0, 0)
            l.AutomaticSize = Enum.AutomaticSize.Y
            l.Font = Enum.Font.Gotham
            l.TextSize = 22
            l.TextColor3 = color or TEXT
            l.TextXAlignment = Enum.TextXAlignment.Left
            l.TextWrapped = true
            l.LayoutOrder = rowCount + 1
            l.RichText = true
            l.Text = "  " .. tostring(text) .. "\n  <font size='16' color='#9AA0B0'>" .. tostring(sub) .. "</font>"
            l.Parent = body
            lastKind, lastLabel, lastColor = "rowsub", nil, nil
            return l
        end
        if lastKind == "row" and lastLabel and lastColor == (color or TEXT) then
            lastLabel.Text = lastLabel.Text .. "\n  " .. tostring(text)
            return lastLabel
        end
        rowCount = rowCount + 1
        local l = Instance.new("TextLabel")
        l.BackgroundTransparency = 1
        l.Size = UDim2.new(1, -10, 0, 0)
        l.AutomaticSize = Enum.AutomaticSize.Y
        l.Font = Enum.Font.Gotham
        l.TextSize = 22
        l.TextColor3 = color or TEXT
        l.TextXAlignment = Enum.TextXAlignment.Left
        l.TextWrapped = true
        l.LayoutOrder = rowCount + 1
        l.Text = "  " .. tostring(text)
        l.Parent = body
        lastKind, lastLabel, lastColor = "row", l, color or TEXT
        return l
    end

    local function escRich(s)
        return (tostring(s):gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;"))
    end
    local function addKV(label, value)
        lineCount = lineCount + 1
        local line = "  <font color='#E8E8EE'>" .. escRich(label) .. "</font>：<font color='#9AA0B0'>" .. escRich(value) .. "</font>"
        if lastKind == "kv" and lastLabel then
            lastLabel.Text = lastLabel.Text .. "\n" .. line
            return lastLabel
        end
        rowCount = rowCount + 1
        local l = Instance.new("TextLabel")
        l.BackgroundTransparency = 1
        l.Size = UDim2.new(1, -10, 0, 0)
        l.AutomaticSize = Enum.AutomaticSize.Y
        l.Font = Enum.Font.Gotham
        l.TextSize = 16
        l.TextColor3 = Color3.fromRGB(200, 204, 216)
        l.TextXAlignment = Enum.TextXAlignment.Left
        l.TextWrapped = true
        l.RichText = true
        l.LayoutOrder = rowCount + 1
        l.Text = line
        l.Parent = body
        lastKind, lastLabel, lastColor = "kv", l, nil
        return l
    end

    local function addSub(text)
        lineCount = lineCount + 1
        if lastKind == "sub" and lastLabel then
            lastLabel.Text = lastLabel.Text .. "\n  " .. tostring(text)
            return lastLabel
        end
        rowCount = rowCount + 1
        local l = Instance.new("TextLabel")
        l.BackgroundTransparency = 1
        l.Size = UDim2.new(1, -10, 0, 0)
        l.AutomaticSize = Enum.AutomaticSize.Y
        l.Font = Enum.Font.GothamBold
        l.TextSize = 17
        l.TextColor3 = Color3.fromRGB(255, 210, 140)
        l.TextXAlignment = Enum.TextXAlignment.Left
        l.TextWrapped = true
        l.LayoutOrder = rowCount + 1
        l.Text = "  " .. tostring(text)
        l.Parent = body
        lastKind, lastLabel, lastColor = "sub", l, nil
        return l
    end

    local function addKeyRow(label, value, minLabelScale)
        lineCount = lineCount + 1
        lastKind, lastLabel, lastColor = nil, nil, nil
        rowCount = rowCount + 1
        local row = Instance.new("Frame")
        row.BackgroundTransparency = 1
        row.BorderSizePixel = 0
        row.Size = UDim2.new(1, -10, 0, 26)
        row.LayoutOrder = rowCount + 1
        row.Parent = body

        local rowW = 191.6
        local labelText = "  " .. tostring(label)
        local labelPx = measure(labelText, 22, Enum.Font.Gotham) + 4
        local ls = math.clamp(labelPx / rowW, minLabelScale or 0.3, 0.72)

        local l = Instance.new("TextLabel")
        l.BackgroundTransparency = 1
        l.Size = UDim2.new(ls, 0, 1, 0)
        l.Font = Enum.Font.Gotham
        l.TextSize = 22
        l.TextColor3 = TEXT
        l.TextXAlignment = Enum.TextXAlignment.Left
        l.TextScaled = true
        l.Text = labelText
        l.Parent = row

        local lc = Instance.new("UITextSizeConstraint")
        lc.MaxTextSize = 22
        lc.MinTextSize = 10
        lc.Parent = l

        local v = Instance.new("TextLabel")
        v.BackgroundTransparency = 1
        v.Position = UDim2.new(ls, 0, 0, 0)
        v.Size = UDim2.new(1 - ls, 0, 1, 0)
        v.Font = Enum.Font.Gotham
        v.TextSize = 22
        v.TextColor3 = TEXT
        v.TextXAlignment = Enum.TextXAlignment.Right
        v.TextScaled = true
        v.Text = tostring(value)
        v.Parent = row

        local c = Instance.new("UITextSizeConstraint")
        c.MaxTextSize = 22
        c.MinTextSize = 8
        c.Parent = v

        return row, v
    end

    local function addQuestRow(desc, cur, tgt)
        lineCount = lineCount + 1
        lastKind, lastLabel, lastColor = nil, nil, nil
        rowCount = rowCount + 1
        local pct = (tgt and tgt > 0) and math.clamp(cur / tgt, 0, 1) or 0

        local row = Instance.new("Frame")
        row.BackgroundTransparency = 1
        row.BorderSizePixel = 0
        row.Size = UDim2.new(1, -10, 0, 0)
        row.AutomaticSize = Enum.AutomaticSize.Y
        row.LayoutOrder = rowCount + 1
        row.Parent = body

        local rl = Instance.new("UIListLayout")
        rl.Padding = UDim.new(0, 4)
        rl.SortOrder = Enum.SortOrder.LayoutOrder
        rl.Parent = row

        local d = Instance.new("TextLabel")
        d.BackgroundTransparency = 1
        d.Size = UDim2.new(1, 0, 0, 0)
        d.AutomaticSize = Enum.AutomaticSize.Y
        d.Font = Enum.Font.Gotham
        d.TextSize = 16
        d.TextColor3 = Color3.fromRGB(196, 200, 214)
        d.TextXAlignment = Enum.TextXAlignment.Left
        d.TextWrapped = true
        d.Text = "  " .. tostring(desc)
        d.LayoutOrder = 1
        d.Parent = row

        local bottom = Instance.new("Frame")
        bottom.BackgroundTransparency = 1
        bottom.BorderSizePixel = 0
        bottom.Size = UDim2.new(1, 0, 0, 16)
        bottom.LayoutOrder = 2
        bottom.Parent = row

        local bar = Instance.new("Frame")
        bar.BackgroundColor3 = Color3.fromRGB(52, 54, 62)
        bar.BorderSizePixel = 0
        bar.Position = UDim2.new(0, 4, 0.5, -3)
        bar.Size = UDim2.new(1, -100, 0, 6)
        bar.Parent = bottom

        local fill = Instance.new("Frame")
        fill.BackgroundColor3 = ACCENT
        fill.BorderSizePixel = 0
        fill.Size = UDim2.new(pct, 0, 1, 0)
        fill.Parent = bar

        local num = Instance.new("TextLabel")
        num.BackgroundTransparency = 1
        num.Position = UDim2.new(1, -92, 0, 0)
        num.Size = UDim2.new(0, 92, 1, 0)
        num.Font = Enum.Font.GothamMedium
        num.TextSize = 14
        num.TextColor3 = Color3.fromRGB(210, 214, 226)
        num.TextXAlignment = Enum.TextXAlignment.Right
        num.Text = string.format("%d/%d (%d%%)", cur, tgt or 0, math.floor(pct * 100 + 0.5))
        num.Parent = bottom

        return row
    end

    local function addCharRow(name, level, cur, max)
        lineCount = lineCount + 1
        lastKind, lastLabel, lastColor = nil, nil, nil
        rowCount = rowCount + 1
        local pct = (max and max > 0) and math.clamp(cur / max, 0, 1) or 0

        local row = Instance.new("Frame")
        row.BackgroundTransparency = 1
        row.BorderSizePixel = 0
        row.Size = UDim2.new(1, -10, 0, 0)
        row.AutomaticSize = Enum.AutomaticSize.Y
        row.LayoutOrder = rowCount + 1
        row.Parent = body

        local rl = Instance.new("UIListLayout")
        rl.Padding = UDim.new(0, 2)
        rl.SortOrder = Enum.SortOrder.LayoutOrder
        rl.Parent = row

        local top = Instance.new("Frame")
        top.BackgroundTransparency = 1
        top.BorderSizePixel = 0
        top.Size = UDim2.new(1, 0, 0, 26)
        top.LayoutOrder = 1
        top.Parent = row

        local nameLabel = Instance.new("TextLabel")
        nameLabel.BackgroundTransparency = 1
        nameLabel.Size = UDim2.new(0.7, 0, 1, 0)
        nameLabel.Font = Enum.Font.Gotham
        nameLabel.TextSize = 22
        nameLabel.TextColor3 = TEXT
        nameLabel.TextXAlignment = Enum.TextXAlignment.Left
        nameLabel.Text = "  " .. tostring(name)
        nameLabel.Parent = top

        local levelLabel = Instance.new("TextLabel")
        levelLabel.BackgroundTransparency = 1
        levelLabel.Position = UDim2.new(0.7, 0, 0, 0)
        levelLabel.Size = UDim2.new(0.3, 0, 1, 0)
        levelLabel.Font = Enum.Font.GothamBold
        levelLabel.TextSize = 22
        levelLabel.TextColor3 = ACCENT
        levelLabel.TextXAlignment = Enum.TextXAlignment.Right
        levelLabel.Text = "Lv." .. tostring(level)
        levelLabel.Parent = top

        local info = Instance.new("TextLabel")
        info.BackgroundTransparency = 1
        info.Size = UDim2.new(1, 0, 0, 18)
        info.Font = Enum.Font.GothamMedium
        info.TextSize = 16
        info.TextColor3 = Color3.fromRGB(170, 176, 192)
        info.TextXAlignment = Enum.TextXAlignment.Left
        info.Text = string.format("  经验 %s / %s  (%d%%)", tostring(cur), tostring(max or 0), math.floor(pct * 100 + 0.5))
        info.LayoutOrder = 2
        info.Parent = row

        local bar = Instance.new("Frame")
        bar.BackgroundColor3 = Color3.fromRGB(52, 54, 62)
        bar.BorderSizePixel = 0
        bar.Size = UDim2.new(1, -2, 0, 5)
        bar.LayoutOrder = 3
        bar.Parent = row

        local fill = Instance.new("Frame")
        fill.BackgroundColor3 = ACCENT
        fill.BorderSizePixel = 0
        fill.Size = UDim2.new(pct, 0, 1, 0)
        fill.Parent = bar

        return row, levelLabel, info, fill
    end

    local function addToggle(text, state, onClick)
        lineCount = lineCount + 1
        lastKind, lastLabel, lastColor = nil, nil, nil
        rowCount = rowCount + 1
        local btn = Instance.new("TextButton")
        btn.BackgroundTransparency = 1
        btn.BorderSizePixel = 0
        btn.Size = UDim2.new(1, -10, 0, 0)
        btn.AutomaticSize = Enum.AutomaticSize.Y
        btn.Font = Enum.Font.GothamMedium
        btn.TextSize = 20
        btn.TextColor3 = TEXT
        btn.TextXAlignment = Enum.TextXAlignment.Left
        btn.TextWrapped = true
        btn.LayoutOrder = rowCount + 1
        btn.Parent = body
        local on = state == true
        local function refresh()
            btn.Text = "  " .. tostring(text) .. "：" .. (on and "开启" or "关闭")
            btn.TextColor3 = on and ACCENT or TEXT
        end
        refresh()
        btn.MouseButton1Click:Connect(function()
            on = not on
            refresh()
            if onClick then pcall(onClick, on) end
        end)
        return btn, refresh
    end

    local function addButton(text, onClick)
        lineCount = lineCount + 1
        lastKind, lastLabel, lastColor = nil, nil, nil
        rowCount = rowCount + 1
        local btn = Instance.new("TextButton")
        btn.BackgroundTransparency = 1
        btn.BorderSizePixel = 0
        btn.Size = UDim2.new(1, -10, 0, 0)
        btn.AutomaticSize = Enum.AutomaticSize.Y
        btn.Font = Enum.Font.GothamMedium
        btn.TextSize = 20
        btn.TextColor3 = Color3.fromRGB(255, 120, 120)
        btn.TextXAlignment = Enum.TextXAlignment.Left
        btn.TextWrapped = true
        btn.LayoutOrder = rowCount + 1
        btn.Text = "  " .. tostring(text)
        btn.Parent = body
        btn.MouseButton1Click:Connect(function()
            if onClick then pcall(onClick) end
        end)
        return btn
    end

    local function addItem(text)
        lineCount = lineCount + 1
        lastKind, lastLabel, lastColor = nil, nil, nil
        rowCount = rowCount + 1
        local l = Instance.new("TextLabel")
        l.BackgroundTransparency = 1
        l.Size = UDim2.new(1, -10, 0, 26)
        l.Font = Enum.Font.Gotham
        l.TextSize = 22
        l.TextColor3 = TEXT
        l.TextXAlignment = Enum.TextXAlignment.Left
        l.TextWrapped = false
        l.TextScaled = true
        l.LayoutOrder = rowCount + 1
        l.Text = "  " .. tostring(text)
        l.Parent = body
        local c = Instance.new("UITextSizeConstraint")
        c.MaxTextSize = 22
        c.MinTextSize = 12
        c.Parent = l
        return l
    end

    local function addBlock(text, size)
        lineCount = lineCount + 1
        lastKind, lastLabel, lastColor = nil, nil, nil
        rowCount = rowCount + 1
        local l = Instance.new("TextLabel")
        l.BackgroundTransparency = 1
        l.Size = UDim2.new(1, -10, 0, 0)
        l.AutomaticSize = Enum.AutomaticSize.Y
        l.Font = Enum.Font.Gotham
        l.TextSize = size or 16
        l.TextColor3 = Color3.fromRGB(200, 204, 216)
        l.TextXAlignment = Enum.TextXAlignment.Left
        l.TextWrapped = true
        l.LayoutOrder = rowCount + 1
        l.Text = "  " .. tostring(text)
        l.Parent = body
        return l
    end

    local function clearRows()
        for _, c in ipairs(body:GetChildren()) do
            if not (c:IsA("UIListLayout") or c:IsA("UIPadding") or c:IsA("UIScale")) then
                c:Destroy()
            end
        end
        lastKind, lastLabel, lastColor = nil, nil, nil
    end

    local built = false
    ensureBuilt = function()
        if built then return end
        built = true
        if builder then
            builder(addRow, addCharRow, addKeyRow, addQuestRow, addKV, addSub, addToggle, addBlock, addButton, addItem, clearRows)
        end
        if SECTION_ONBUILT then pcall(SECTION_ONBUILT, sec) end
    end

    return addRow, addCharRow, addKeyRow, addQuestRow, addKV, addSub, sec, addToggle, addBlock, addButton, addItem, body, clearRows, ensureBuilt
end

local LocalizationService = game:GetService("LocalizationService")
local TRANSLATOR = getgenv().__PI_TRANSLATOR
if TRANSLATOR == nil then
    local okT, t = pcall(function() return LocalizationService:GetTranslatorForPlayerAsync(lp) end)
    TRANSLATOR = (okT and t) or false
    getgenv().__PI_TRANSLATOR = TRANSLATOR
end
local TR_CACHE = getgenv().__PI_TR_CACHE
if not TR_CACHE then TR_CACHE = {}; getgenv().__PI_TR_CACHE = TR_CACHE end
local function trGame(s)
    s = tostring(s or "")
    if s == "" or not TRANSLATOR then return s end
    local c = TR_CACHE[s]
    if c ~= nil then return c end
    local ok, v = pcall(function() return TRANSLATOR:Translate(game, s) end)
    local r = (ok and type(v) == "string" and v ~= "") and v or s
    TR_CACHE[s] = r
    return r
end

local function trText(s)
    s = tostring(s or "")
    local g = trGame(s)
    if g ~= "" and g ~= s then return g end
    local z = LT_MAP[s]
    if z and z ~= "" then return z end
    return s
end

local EMOTE_CACHE = getgenv().__PI_EMOTE_CACHE
if not EMOTE_CACHE then EMOTE_CACHE = {}; getgenv().__PI_EMOTE_CACHE = EMOTE_CACHE end

local function emoteInfo(name)
    local c = EMOTE_CACHE[name]
    if c then return c end
    local dn = name
    local root = R.Assets:FindFirstChild("Emotes")
    local m = root and root:FindFirstChild(name)
    if m and m:IsA("ModuleScript") then
        local ok, t = pcall(require, m)
        if ok and type(t) == "table" and type(t.DisplayName) == "string" and t.DisplayName ~= "" then
            dn = t.DisplayName
        end
    end
    EMOTE_CACHE[name] = dn
    return dn
end

local SKIN_CACHE = getgenv().__PI_SKIN_CACHE
if not SKIN_CACHE then SKIN_CACHE = {}; getgenv().__PI_SKIN_CACHE = SKIN_CACHE end

local function skinInfo(id)
    local c = SKIN_CACHE[id]
    if c then return c.display, c.char end
    local display, char = nil, nil
    local root = R.Assets:FindFirstChild("Skins")
    if root then
        for _, cat in ipairs(root:GetChildren()) do
            for _, ch in ipairs(cat:GetChildren()) do
                local f = ch:FindFirstChild(id)
                if f then
                    char = ch.Name
                    local cfg = f:FindFirstChild("Config")
                    if cfg and cfg:IsA("ModuleScript") then
                        local ok, t = pcall(require, cfg)
                        if ok and type(t) == "table" and type(t.DisplayName) == "string" then
                            display = t.DisplayName
                        end
                    end
                    break
                end
            end
            if char then break end
        end
    end
    SKIN_CACHE[id] = { display = display, char = char }
    return display, char
end

local STICKER_CACHE = getgenv().__PI_STICKER_CACHE
if not STICKER_CACHE then STICKER_CACHE = {}; getgenv().__PI_STICKER_CACHE = STICKER_CACHE end

local function stickerInfo(name, packName)
    local key = tostring(packName or "") .. "/" .. tostring(name)
    local c = STICKER_CACHE[key]
    if c then return c end
    local dn = name
    local function readPack(pack)
        if not pack then return false end
        local item = pack:FindFirstChild(name)
        if item and item:IsA("ModuleScript") then
            local ok, t = pcall(require, item)
            if ok and type(t) == "table" then
                dn = tostring(t.DisplayName or t.Message or name)
                return true
            end
        end
        return false
    end
    local root = R.Assets:FindFirstChild("Messages")
    if root then
        if packName and packName ~= "" then
            readPack(root:FindFirstChild(packName))
        end
        if dn == name then
            for _, pack in ipairs(root:GetChildren()) do
                if readPack(pack) then break end
            end
        end
    end
    STICKER_CACHE[key] = dn
    return dn
end

local PRODUCT_NAME = getgenv().__PI_PRODUCT_NAME
if not PRODUCT_NAME then
    PRODUCT_NAME = {}
    local function scanProducts(mod)
        if not mod or not mod:IsA("ModuleScript") then return end
        local ok, list = pcall(require, mod)
        if not ok or type(list) ~= "table" then return end
        for _, grp in ipairs(list) do
            local contents = type(grp) == "table" and grp.Contents
            if type(contents) == "table" then
                for id, v in pairs(contents) do
                    if type(v) == "table" then
                        local dn = v.DisplayName or v.Name or v.Title
                        if type(dn) == "string" and dn ~= "" then
                            PRODUCT_NAME[tostring(id)] = dn
                            if v.GiftingID ~= nil then PRODUCT_NAME[tostring(v.GiftingID)] = dn end
                        end
                    end
                end
            end
        end
    end
    local sch = R.Modules and R.Modules:FindFirstChild("Schematics")
    if sch then
        scanProducts(sch:FindFirstChild("Products"))
        scanProducts(sch:FindFirstChild("FeaturedProducts"))
    end
    getgenv().__PI_PRODUCT_NAME = PRODUCT_NAME
end
local function productName(id)
    id = tostring(id or "")
    return PRODUCT_NAME[id] or id
end

local BANNER_NAME = getgenv().__PI_BANNER_NAME
if BANNER_NAME == nil then
    BANNER_NAME = {}
    local sch = R.Modules and R.Modules:FindFirstChild("Schematics")
    local mod = sch and sch:FindFirstChild("Banners")
    if mod and mod:IsA("ModuleScript") then
        local ok, t = pcall(require, mod)
        if ok and type(t) == "table" then
            for k, v in pairs(t) do
                if type(v) == "table" and type(v.DisplayName) == "string" then
                    BANNER_NAME[k] = v.DisplayName
                end
            end
        end
    end
    getgenv().__PI_BANNER_NAME = BANNER_NAME
end
local function bannerName(key)
    key = tostring(key or "")
    return BANNER_NAME[key] or key
end

local function slotsOf(value)
    local out = {}
    if type(value) ~= "string" then return out end
    local i = 0
    for part in string.gmatch(value, "([^|]*)") do
        i = i + 1
        local nm = part:gsub("^%s+", ""):gsub("%s+$", "")
        if nm ~= "" and nm ~= "nil" then
            out[#out + 1] = { slot = i, name = nm }
        end
    end
    return out
end

local SETTING_GROUP_ZH = {
    Game = "游戏", Audio = "音频", Accessibility = "辅助功能",
    Customization = "自定义", Advanced = "高级", Optimization = "优化",
    Emote = "表情", Privacy = "隐私", Keybinds = "按键绑定",
    MobileKeybinds = "移动端按键",
}

local SIDE_SLICE = Rect.new(16, 16, 397, 846)
local function fixSideOutline(side)
    if not side then return end
    local bg = side:FindFirstChild("Background")
    local ol = bg and bg:FindFirstChild("Outline")
    if ol and ol:IsA("ImageLabel") and ol.ScaleType == Enum.ScaleType.Slice then
        if ol.SliceCenter ~= SIDE_SLICE then
            ol.SliceCenter = SIDE_SLICE
        end
    end
end

local function buildRight(o, p, pd, watchValue, setText, watchAttr)
    local old = o:FindFirstChild("PlayerInfoRight")
    if old then pcall(function() old:Destroy() end) end

    local pl = R.Modules:FindFirstChild("Utilities")
    local profMod = pl and pl:FindFirstChild("PlayerList")
    profMod = profMod and profMod:FindFirstChild("Profile")
    local tpl = profMod and profMod:FindFirstChild("PlayerInfo")
    local tplSide = tpl and tpl:FindFirstChild("SideFrame")
    if not tplSide then return end

    local side = tplSide:Clone()
    side.Name = "PlayerInfoRight"
    side.AnchorPoint = Vector2.new(0, 0)
    side.Position = UDim2.new(1.0143, 0, 0, 0)
    side.Size = tplSide.Size
    side.ZIndex = 3
    side.Visible = true
    fixSideOutline(side)
    side.Parent = o

    local b = side:FindFirstChild("BodyFrame")
    if not b then side:Destroy() return end
    local show = b:FindFirstChild("ShowcaseSelectFrame")
    if show then show:Destroy() end
    local bg = b:FindFirstChild("BackgroundSelectFrame")
    if bg then bg:Destroy() end

    local hf = b:FindFirstChild("HeaderFrame")
    local hl = hf and hf:FindFirstChild("TextFrame")
    hl = hl and hl:FindFirstChild("HeaderLabel")
    if hl then hl.Text = "更多信息" end

    local cb = hf and hf:FindFirstChild("CloseButton")
    if cb and cb:IsA("GuiButton") then
        cb.MouseButton1Click:Connect(function()
            side.Visible = false
        end)
    end

    beginSections("R")
    local s = Instance.new("ScrollingFrame")
    s.Name = "PlayerInfoRightScroll"
    s.Position = UDim2.new(0, 10, 0.20, 0)
    s.Size = UDim2.new(1, -20, 0.78, -6)
    s.BackgroundTransparency = 1
    s.BorderSizePixel = 0
    s.ScrollBarThickness = 2
    s.CanvasSize = UDim2.new(0, 0, 0, 100000)
    s.AutomaticCanvasSize = Enum.AutomaticSize.None
    s.ScrollingDirection = Enum.ScrollingDirection.Y

    local lay = Instance.new("UIListLayout")
    lay.Padding = UDim.new(0, 10)
    lay.SortOrder = Enum.SortOrder.LayoutOrder
    lay.Parent = s
    bindCanvas(s, lay)

    local order = 0
    local function nextOrder()
        order = order + 1
        return order
    end

    local eq = pd:FindFirstChild("Equipped")
    local pur = pd:FindFirstChild("Purchased")

    makeSection(s, "当前角色与皮肤", nextOrder(), function(addRow, _, addKeyRow, _, _, addSub, _, _, _, addItem)
        local function roleText(v)
            if type(v) ~= "string" or v == "" then return "无" end
            if v == "Randomized" then return "随机" end
            return zhName(v)
        end
        local forcedRandom = workspace:GetAttribute("ForcedServerGamemode") == "Randomizer"
        local killerVal = eq and eq:FindFirstChild("Killer")
        local survivorVal = eq and eq:FindFirstChild("Survivor")
        local killerItem = addItem("当前装备杀手：" .. (forcedRandom and "随机" or roleText(V(eq, "Killer"))))
        local survItem = addItem("当前装备幸存者：" .. (forcedRandom and "随机" or roleText(V(eq, "Survivor"))))
        if watchValue and setText then
            if killerVal then
                watchValue(killerVal, function()
                    setText(killerItem, "  当前装备杀手：" .. (forcedRandom and "随机" or roleText(killerVal.Value)))
                end)
            end
            if survivorVal then
                watchValue(survivorVal, function()
                    setText(survItem, "  当前装备幸存者：" .. (forcedRandom and "随机" or roleText(survivorVal.Value)))
                end)
            end
        end
        local skins = eq and eq:FindFirstChild("Skins")
        local list = {}
        if skins then
            for _, c in ipairs(skins:GetChildren()) do
                local ok, v = pcall(function() return c.Value end)
                if ok and type(v) == "string" and v ~= "" then
                    local dn = skinInfo(v)
                    list[#list + 1] = trText(dn or v) .. "（" .. zhName(c.Name) .. "）"
                end
            end
        end
        table.sort(list)
        if #list == 0 then
            addSub("已装备皮肤")
            addRow("无")
        else
            addSub("已装备皮肤（" .. #list .. "）")
            for _, nm in ipairs(list) do addItem(nm) end
        end
    end)

    makeSection(s, "收藏的角色与皮肤", nextOrder(), function(addRow, _, addKeyRow, _, _, addSub, _, _, _, addItem)
        local fav = pd:FindFirstChild("Favorites")
        if not fav then
            addRow("无")
            return
        end
        local function favNames(folder)
            local out = {}
            if folder then
                for _, c in ipairs(folder:GetChildren()) do
                    if c:IsA("BoolValue") and c.Value then out[#out + 1] = zhName(c.Name) end
                end
            end
            table.sort(out)
            return out
        end
        local kList = favNames(fav:FindFirstChild("Killers"))
        local sList = favNames(fav:FindFirstChild("Survivors"))
        local skF = fav:FindFirstChild("Skins")
        local skins = {}
        if skF then
            for _, cf in ipairs(skF:GetChildren()) do
                for _, sv in ipairs(cf:GetChildren()) do
                    if sv:IsA("BoolValue") and sv.Value then
                        local dn = skinInfo(sv.Name)
                        skins[#skins + 1] = trText(dn or sv.Name) .. "（" .. zhName(cf.Name) .. "）"
                    end
                end
            end
        end
        table.sort(skins)
        if #kList == 0 and #sList == 0 and #skins == 0 then
            addRow("无")
            return
        end
        if #kList > 0 then
            addSub("收藏杀手（" .. #kList .. "）")
            for _, nm in ipairs(kList) do addItem(nm) end
        end
        if #sList > 0 then
            addSub("收藏幸存者（" .. #sList .. "）")
            for _, nm in ipairs(sList) do addItem(nm) end
        end
        if #skins > 0 then
            addSub("收藏皮肤（" .. #skins .. "）")
            for _, nm in ipairs(skins) do addItem(nm) end
        end
    end)

    makeSection(s, "旧版里程碑", nextOrder(), function(addRow, _, addKeyRow)
        local ad = pd:FindFirstChild("AchievementsData")
        local cnt = 0
        if ad then
            local items = {}
            for _, v in ipairs(ad:GetChildren()) do
                local nm = v.Name
                if #nm > 16 and nm:sub(-16) == "LegacyMilestones" then
                    items[#items + 1] = v
                end
            end
            table.sort(items, function(a, b2) return a.Name < b2.Name end)
            for _, v in ipairs(items) do
                local char = v.Name:sub(1, #v.Name - 16)
                local ok, val = pcall(function() return v.Value end)
                if not ok then val = 0 end
                addKeyRow(zhName(char), tostring(val), 0.4)
                cnt = cnt + 1
            end
        end
        if cnt == 0 then addRow("无") end
    end)

    makeSection(s, "地图胜场", nextOrder(), function(addRow)
        local prof = pd:FindFirstChild("Profile")
        local mw = prof and prof:FindFirstChild("MapWins")
        if not mw then
            addRow("无")
            return
        end
        local lt = getgenv().__PI_LT_MAP or LT_MAP
        local norm = function(s) return (tostring(s):lower():gsub("[^%w]", "")) end
        local function mapZh(id)
            local nid = norm(id)
            local bestV, bestLen = nil, -1
            for k, v in pairs(lt) do
                local nk = norm(k)
                if #nk >= 4 and #nk <= #nid + 24 and (nk == nid or nk:sub(1, #nid) == nid or nid:sub(1, #nk) == nk) then
                    if #nk > bestLen then bestV, bestLen = v, #nk end
                end
            end
            if bestV then
                local zh = tostring(bestV):gsub("<[^>]->", "")
                if zh ~= "" then return zh end
            end
            return id
        end
        local list = {}
        for _, d in ipairs(mw:GetChildren()) do
            local sN, kN = 0, 0
            local sv = d:FindFirstChild("Survivor")
            if sv and sv:IsA("ValueBase") then sN = tonumber(sv.Value) or 0 end
            local kv = d:FindFirstChild("Killer")
            if kv and kv:IsA("ValueBase") then kN = tonumber(kv.Value) or 0 end
            if sN > 0 or kN > 0 then
                list[#list + 1] = { total = sN + kN, name = mapZh(d.Name), s = sN, k = kN }
            end
        end
        table.sort(list, function(a, b2)
            if a.total ~= b2.total then return a.total > b2.total end
            return a.name < b2.name
        end)
        if #list == 0 then
            addRow("无")
        else
            for _, it in ipairs(list) do
                addRow(it.name, nil, "幸存者胜 " .. it.s .. " 场 · 杀手胜 " .. it.k .. " 场")
            end
        end
    end)

    makeSection(s, "其他", nextOrder(), function(addRow, _, addKeyRow)
        local function gearsText()
            if p:GetAttribute("MatchState") ~= "Playing" then return "不在局内" end
            return tostring(tonumber(p:GetAttribute("Gears")) or 0)
        end
        local _, lbl = addKeyRow("当前拥有齿轮数量", gearsText(), 0.3)
        if watchAttr and setText then
            watchAttr(p, "Gears", function() setText(lbl, gearsText()) end)
            watchAttr(p, "MatchState", function() setText(lbl, gearsText()) end)
        end
    end)

    makeSection(s, "已装备表情", nextOrder(), function(addRow, _, addKeyRow, _, addKV)
        local list = slotsOf(V(eq, "Emotes"))
        if #list == 0 then
            addRow("无")
        else
            for _, it in ipairs(list) do
                addKV("槽位 " .. it.slot, trText(emoteInfo(it.name)))
            end
        end
    end)

    makeSection(s, "已装备贴纸", nextOrder(), function(addRow, _, addKeyRow, _, addKV)
        local packName = V(eq, "StickerPack")
        local list = slotsOf(V(eq, "EmoteStickers"))
        if #list == 0 then
            addRow("无")
        else
            for _, it in ipairs(list) do
                addKV("槽位 " .. it.slot, trText(stickerInfo(it.name, packName)))
            end
        end
    end)

    makeSection(s, "额外表情", nextOrder(), function(addRow, _, addKeyRow, _, addKV)
        local list = slotsOf(V(eq, "ExtraEmotes"))
        if #list == 0 then
            addRow("无")
        else
            for _, it in ipairs(list) do
                addKV("槽位 " .. it.slot, trText(emoteInfo(it.name)))
            end
        end
    end)

    makeSection(s, "额外贴纸", nextOrder(), function(addRow, _, addKeyRow, _, addKV)
        local packName = V(eq, "StickerPack")
        local list = slotsOf(V(eq, "ExtraEmoteStickers"))
        if #list == 0 then
            addRow("无")
        else
            for _, it in ipairs(list) do
                addKV("槽位 " .. it.slot, trText(stickerInfo(it.name, packName)))
            end
        end
    end)

    makeSection(s, "贴纸包", nextOrder(), function(addRow, _, addKeyRow, _, addKV)
        local packName = V(eq, "StickerPack")
        if type(packName) ~= "string" or packName == "" then packName = "Default" end
        addKV("当前装备", trText(packName))
        local root = R.Assets:FindFirstChild("Messages")
        local pack = root and root:FindFirstChild(packName)
        if pack then
            local names = {}
            for _, item in ipairs(pack:GetChildren()) do
                names[#names + 1] = trText(stickerInfo(item.Name, packName))
            end
            addKV("包含贴纸", table.concat(names, "、"))
        end
    end)

    do
        local sk = pur and pur:FindFirstChild("Skins")
        local n = sk and #sk:GetChildren() or 0
        makeSection(s, "拥有的皮肤（" .. n .. "）", nextOrder(), function(addRow, _, _, _, _, _, _, _, _, addItem)
            local entries = {}
            if sk then
                for _, v in ipairs(sk:GetChildren()) do
                    local dn, char = skinInfo(v.Name)
                    local label = trText(dn or v.Name)
                    if char then label = label .. "（" .. zhName(char) .. "）" end
                    entries[#entries + 1] = { label = label, id = v.Name }
                end
            end
            table.sort(entries, function(a, b2) return a.label < b2.label end)
            if #entries == 0 then
                addRow("无")
            else
                for _, it in ipairs(entries) do
                    addItem(it.label)
                end
            end
        end)
    end

    do
        local f = pur and pur:FindFirstChild("Emotes")
        local n = f and #f:GetChildren() or 0
        makeSection(s, "拥有的表情（" .. n .. "）", nextOrder(), function(addRow, _, _, _, _, _, _, _, _, addItem)
            local entries = {}
            if f then
                for _, v in ipairs(f:GetChildren()) do
                    entries[#entries + 1] = { label = trText(emoteInfo(v.Name)), id = v.Name }
                end
            end
            table.sort(entries, function(a, b2) return a.label < b2.label end)
            if #entries == 0 then
                addRow("无")
            else
                for _, it in ipairs(entries) do
                    addItem(it.label)
                end
            end
        end)
    end

    do
        local f = pur and pur:FindFirstChild("Messages")
        local n = f and #f:GetChildren() or 0
        makeSection(s, "拥有的贴纸包（" .. n .. "）", nextOrder(), function(addRow, _, _, _, addKV)
            local entries = {}
            if f then
                for _, v in ipairs(f:GetChildren()) do
                    entries[#entries + 1] = { label = trText(v.Name), count = #v:GetChildren() }
                end
            end
            if #entries == 0 then
                addRow("无")
            else
                for _, it in ipairs(entries) do
                    addKV(it.label, it.count .. " 张贴纸")
                end
            end
        end)
    end

    do
        local f = pur and pur:FindFirstChild("Gamepasses")
        local n = f and #f:GetChildren() or 0
        makeSection(s, "拥有的通行证（" .. n .. "）", nextOrder(), function(addRow, _, _, _, addKV)
            local entries = {}
            if f then
                for _, v in ipairs(f:GetChildren()) do
                    entries[#entries + 1] = trText(productName(v.Name))
                end
            end
            if #entries == 0 then
                addRow("无")
            else
                for _, nm in ipairs(entries) do
                    addKV(nm, "已拥有")
                end
            end
        end)
    end

    do
        local parts = {}
        for _, nm in ipairs({"Packs", "Banners", "Assets"}) do
            local f = pur and pur:FindFirstChild(nm)
            if f then
                for _, v in ipairs(f:GetChildren()) do
                    local label = nm == "Banners" and bannerName(v.Name) or productName(v.Name)
                    parts[#parts + 1] = trText(label)
                end
            end
        end
        makeSection(s, "拥有的卡包与横幅（" .. #parts .. "）", nextOrder(), function(addRow)
            if #parts == 0 then
                addRow("无")
            else
                for _, nm in ipairs(parts) do
                    addRow(nm)
                end
            end
        end)
    end

    makeSection(s, "游戏设置", nextOrder(), function(addRow, _, addKeyRow, _, addKV, addSub)
        local st = pd:FindFirstChild("Settings")
        if not st then
            addRow("无")
        else
            local function addGroup(gname)
                local g = st:FindFirstChild(gname)
                if not g then return end
                addSub(SETTING_GROUP_ZH[gname] or gname)
                for _, v in ipairs(g:GetChildren()) do
                    local ok, val = pcall(function() return v.Value end)
                    if not ok then val = "?" end
                    addKV(settingZh(v.Name), settingValueZh(val))
                end
            end

            for _, gname in ipairs({"Game", "Audio", "Accessibility", "Customization", "Advanced", "Optimization", "Emote", "Privacy"}) do
                addGroup(gname)
            end

            local kb = st:FindFirstChild("Keybinds")
            if kb then
                local pcKeys, padKeys = {}, {}
                for _, v in ipairs(kb:GetChildren()) do
                    local ok, val = pcall(function() return v.Value end)
                    if not ok then val = "?" end
                    local isPad = v.Name:find("Console", 1, true) ~= nil or v.Name:find("~", 1, true) ~= nil
                    local label = settingZh((v.Name:gsub("~Console", ""):gsub("Console$", "")))
                    local entry = { label = label, value = settingValueZh(val), raw = v.Name }
                    if isPad then
                        padKeys[#padKeys + 1] = entry
                    else
                        pcKeys[#pcKeys + 1] = entry
                    end
                end
                addSub("按键绑定（电脑）")
                if #pcKeys == 0 then
                    addKV("无", "")
                else
                    for _, e in ipairs(pcKeys) do addKV(e.label, e.value) end
                end
                addSub("按键绑定（手柄）")
                if #padKeys == 0 then
                    addKV("无", "")
                else
                    for _, e in ipairs(padKeys) do addKV(e.label, e.value) end
                end
            end

            addGroup("MobileKeybinds")
        end
    end)

    local cb = hf and hf:FindFirstChild("CloseButton")
    if cb then
        cb.MouseButton1Click:Connect(function()
            side.Visible = false
        end)
    end

    finishSections()
    s.Parent = b
end

local function applyProfileFit(o)
    if not o or not o.Parent then return end
    for _, c in ipairs(o:GetChildren()) do
        if c:IsA("UIScale") and c.Name ~= "PI_FitScale" then
            pcall(function() c:Destroy() end)
        end
    end
    local us = o:FindFirstChild("PI_FitScale")
    if us and not us:IsA("UIScale") then
        us:Destroy()
        us = nil
    end
    if not us then
        us = Instance.new("UIScale")
        us.Name = "PI_FitScale"
        us.Parent = o
    end

    local fitSize = UDim2.new(0, FIT_W, 0, FIT_H)
    if o.Size ~= fitSize then
        o.Size = fitSize
    end

    local function sideSpan()
        local span = 1
        for _, n in ipairs({"PlayerInfoLeft", "PlayerInfoRight"}) do
            local g = o:FindFirstChild(n)
            if g and g.Visible then span = span + FIT_SIDE_GAP end
        end
        local sf = o:FindFirstChild("SideFrame")
        if sf and sf.Visible and sf.Position.X.Scale >= 0 then
            span = span + FIT_SIDE_GAP
        end
        return span
    end

    local function refit()
        if isStale() or not o.Parent then return end
        local ma = main.AbsoluteSize
        if ma.X < 1 or ma.Y < 1 then return end
        local span = sideSpan()
        local wf = math.min(0.75, 0.98 / span)
        local k = math.min(1, wf * ma.X / FIT_W, 0.55 * ma.Y / FIT_H)
        if k < 0.15 then k = 0.15 end
        if math.abs(us.Scale - k) > 0.0005 then
            us.Scale = k
        end
    end
    refit()

    local key = tostring(o)
    local reg = getgenv().__PI_FIT_REG
    if type(reg) ~= "table" then
        reg = {}
        getgenv().__PI_FIT_REG = reg
    end
    if type(reg[key]) == "table" then
        for _, c in ipairs(reg[key]) do pcall(function() c:Disconnect() end) end
    end
    local conns = {}
    local function add(c)
        if c then conns[#conns + 1] = c end
    end
    add(main:GetPropertyChangedSignal("AbsoluteSize"):Connect(refit))
    local cam = workspace.CurrentCamera
    if cam then
        add(cam:GetPropertyChangedSignal("ViewportSize"):Connect(refit))
    end
    for _, n in ipairs({"PlayerInfoLeft", "PlayerInfoRight", "SideFrame"}) do
        local g = o:FindFirstChild(n)
        if g then
            add(g:GetPropertyChangedSignal("Visible"):Connect(refit))
        end
    end
    add(o.Destroying:Connect(function()
        local rg = getgenv().__PI_FIT_REG
        if type(rg) == "table" and rg[key] then
            for _, c in ipairs(rg[key]) do pcall(function() c:Disconnect() end) end
            rg[key] = nil
        end
    end))
    reg[key] = conns
end

local function trackFaderRoot(fader, root, o)
    if not fader or type(fader._roots) ~= "table" or not root then return end
    if fader._roots[root] then return end
    pcall(function() fader:Track(root) end)
    local nativeRoot = o:FindFirstChild("BodyFrame")
    local nrec = nativeRoot and fader._roots[nativeRoot]
    local run = nrec and nrec.Run
    if run and type(run.Roots) == "table" then
        local rec = fader._roots[root]
        if rec and rec.Run ~= run then
            local alpha = nrec.Alpha or 0
            rec.Run = run
            table.insert(run.Roots, root)
            rec.Alpha = alpha
            for _, slot in ipairs(rec.Slots) do
                if slot.Base ~= 1 then
                    slot.Item[slot.Property] = slot.Base + (1 - slot.Base) * alpha
                end
            end
        end
    end
end

local function attachProfileFade(o)
    if isStale() or not o.Parent then return end
    local profMod = R.Modules:FindFirstChild("Utilities")
    profMod = profMod and profMod:FindFirstChild("PlayerList")
    profMod = profMod and profMod:FindFirstChild("Profile")
    if not profMod then return end
    local okReq, profTbl = pcall(require, profMod)
    if not okReq or type(profTbl) ~= "table" or type(profTbl.Close) ~= "function" then return end
    local fader
    local okUps, ups = pcall(debug.getupvalues, profTbl.Close)
    if okUps and type(ups) == "table" then
        for _, v in pairs(ups) do
            if type(v) == "table" and v.Gui == o and v.Fader then
                fader = v.Fader
                break
            end
        end
    end
    if not fader or type(fader._roots) ~= "table" then return end

    local fm = getgenv().__PI_FADERS
    if type(fm) ~= "table" then fm = {}; getgenv().__PI_FADERS = fm end
    fm[tostring(o)] = fader

    for _, n in ipairs({"PlayerInfoLeft", "PlayerInfoRight"}) do
        trackFaderRoot(fader, o:FindFirstChild(n), o)
    end
end

local function applyProfile(o)
    local T0 = os.clock()
    local nativeSide = o:FindFirstChild("SideFrame")
    local u = o:FindFirstChild("UsernameLabel", true)
    if not (nativeSide and u) then return end
    local name = u.Text:match("@([%w_]+)")
    local p = name and P:FindFirstChild(name)
    if not p or p == lp then return end

    local pd = p:FindFirstChild("PlayerData")
    if not pd then return end
    local st = pd:FindFirstChild("Stats")
    local pur = pd:FindFirstChild("Purchased")

    local liveKey = tostring(o)
    local liveConns = {}
    do
        local reg = getgenv().__PI_LIVE_REG
        if type(reg) ~= "table" then reg = {}; getgenv().__PI_LIVE_REG = reg end
        if type(reg[liveKey]) == "table" then
            for _, c in ipairs(reg[liveKey]) do pcall(function() c:Disconnect() end) end
        end
        reg[liveKey] = liveConns
    end
    local function setText(lbl, txt)
        if lbl and lbl.Text ~= txt then lbl.Text = txt end
    end
    local function watchValue(inst, cb)
        if inst and inst:IsA("ValueBase") then
            liveConns[#liveConns + 1] = inst:GetPropertyChangedSignal("Value"):Connect(function()
                if isStale() then return end
                pcall(cb)
            end)
        end
    end
    local function watchAttr(inst, attr, cb)
        if inst then
            liveConns[#liveConns + 1] = inst:GetAttributeChangedSignal(attr):Connect(function()
                if isStale() then return end
                pcall(cb)
            end)
        end
    end

    nativeSide.Visible = false
    nativeSide.AnchorPoint = Vector2.new(0, 0)
    nativeSide.Position = UDim2.new(1.0143, 0, 0, 0)

    local profMod = R.Modules:FindFirstChild("Utilities")
    profMod = profMod and profMod:FindFirstChild("PlayerList")
    profMod = profMod and profMod:FindFirstChild("Profile")
    local tpl = profMod and profMod:FindFirstChild("PlayerInfo")
    local tplSide = tpl and tpl:FindFirstChild("SideFrame")
    if not tplSide then return end
    local oldLeft = o:FindFirstChild("PlayerInfoLeft")
    if oldLeft then pcall(function() oldLeft:Destroy() end) end
    local side = tplSide:Clone()
    side.Name = "PlayerInfoLeft"
    side.AnchorPoint = Vector2.new(0, 0)
    side.Position = UDim2.new(-0.3543, 0, 0, 0)
    side.Size = tplSide.Size
    side.ZIndex = 3
    side.Visible = true
    fixSideOutline(side)
    side.Parent = o
    local b = side:FindFirstChild("BodyFrame")
    if not b then side:Destroy() return end

    local show = b:FindFirstChild("ShowcaseSelectFrame")
    if show then show:Destroy() end
    local bg = b:FindFirstChild("BackgroundSelectFrame")
    if bg then bg:Destroy() end

    for _, c in ipairs(b:GetChildren()) do
        if c:IsA("ScrollingFrame") then
            pcall(function() c:Destroy() end)
        end
    end

    SECTION_ONBUILT = function(sec)
        local fm = getgenv().__PI_FADERS
        local fader = type(fm) == "table" and fm[tostring(o)] or nil
        if fader then trackFaderRoot(fader, sec, o) end
    end

    beginSections("L")

    local s = Instance.new("ScrollingFrame")
    s.Name = "PlayerInfoScroll"
    s.Position = UDim2.new(0, 10, 0.20, 0)
    s.Size = UDim2.new(1, -20, 0.78, -6)
    s.BackgroundTransparency = 1
    s.BorderSizePixel = 0
    s.ScrollBarThickness = 2
    s.CanvasSize = UDim2.new(0, 0, 0, 100000)
    s.AutomaticCanvasSize = Enum.AutomaticSize.None
    s.ScrollingDirection = Enum.ScrollingDirection.Y

    local list = Instance.new("UIListLayout")
    list.Padding = UDim.new(0, 10)
    list.SortOrder = Enum.SortOrder.LayoutOrder
    list.Parent = s
    bindCanvas(s, list)

    local order = 0
    local function nextOrder()
        order = order + 1
        return order
    end

    local hf = b:FindFirstChild("HeaderFrame")
    local tf = hf and hf:FindFirstChild("TextFrame")
    local hl = tf and tf:FindFirstChild("HeaderLabel")
    if hl then hl.Text = "玩家信息" end

    makeSection(s, "账户", nextOrder(), function(_, _, addKeyRow)
        local function devText()
            local dev = p:GetAttribute("Device")
            return ({ PC = "电脑", Mobile = "手机/平板", Console = "主机", Tablet = "手机/平板" })[dev] or tostring(dev or "未知")
        end
        local function vipText()
            return p:GetAttribute("VIP") == true and "有" or "没有"
        end
        local gen = st and st:FindFirstChild("General")
        local cur = st and st:FindFirstChild("Currency")
        local tpVal = gen and gen:FindFirstChild("TimePlayed")
        local expVal = gen and gen:FindFirstChild("EXPBoostTime")
        local moneyVal = cur and cur:FindFirstChild("Money")
        local rbxVal = cur and cur:FindFirstChild("RbxSpent")
        local netVal = cur and cur:FindFirstChild("NetWorth")
        local function boostText()
            local v = tonumber(V(gen, "EXPBoostTime")) or 0
            return v > 0 and T(v) or "无"
        end
        local function matchText()
            local v = p:GetAttribute("MatchState")
            if v == nil then return "未知" end
            return ({ Lobby = "大厅", Playing = "游戏中", Intermission = "准备中" })[v] or tostring(v)
        end
        local function friendBoostText()
            local v = tonumber(p:GetAttribute("FriendBoost")) or 0
            if v <= 0 then return "无" end
            return string.format("+%d%%", math.floor(v * 100 + 0.5))
        end

        local _, devLbl = addKeyRow("当前设备", devText(), 0.5)
        local _, vipLbl = addKeyRow("VIP", vipText(), 0.3)
        local _, boostLbl = addKeyRow("经验加成剩余", boostText(), 0.42)
        local _, matchLbl = addKeyRow("对局状态", matchText(), 0.42)
        local _, fboostLbl = addKeyRow("好友加成", friendBoostText(), 0.42)
        local _, timeLbl = addKeyRow("游戏时长", T(V(gen, "TimePlayed")), 0.42)
        local _, moneyLbl = addKeyRow("当前拥有金钱", n(V(cur, "Money")) .. "$", 0.4)
        local _, rbxLbl = addKeyRow("充值Robux", n(V(cur, "RbxSpent")) .. " R$", 0.42)
        local _, netLbl = addKeyRow("游戏总赚取", n(V(cur, "NetWorth")) .. "$", 0.42)

        watchAttr(p, "Device", function() setText(devLbl, devText()) end)
        watchAttr(p, "VIP", function() setText(vipLbl, vipText()) end)
        watchAttr(p, "MatchState", function() setText(matchLbl, matchText()) end)
        watchAttr(p, "FriendBoost", function() setText(fboostLbl, friendBoostText()) end)
        if expVal and expVal:IsA("ValueBase") then
            local lastSec = math.floor(tonumber(expVal.Value) or 0)
            watchValue(expVal, function()
                local v = tonumber(expVal.Value) or 0
                local sec = math.floor(v)
                if sec == lastSec then return end
                lastSec = sec
                setText(boostLbl, v > 0 and T(v) or "无")
            end)
        end
        if tpVal and tpVal:IsA("ValueBase") then
            local lastSec = math.floor(tonumber(tpVal.Value) or 0)
            watchValue(tpVal, function()
                local v = tonumber(tpVal.Value) or 0
                local sec = math.floor(v)
                if sec == lastSec then return end
                lastSec = sec
                setText(timeLbl, T(v))
            end)
        end
        if moneyVal then watchValue(moneyVal, function() setText(moneyLbl, n(moneyVal.Value) .. "$") end) end
        if rbxVal then watchValue(rbxVal, function() setText(rbxLbl, n(rbxVal.Value) .. " R$") end) end
        if netVal then watchValue(netVal, function() setText(netLbl, n(netVal.Value) .. "$") end) end
    end)

    makeSection(s, "战绩", nextOrder(), function(_, _, addKeyRow)
        local ks = st and st:FindFirstChild("KillerStats")
        local ss = st and st:FindFirstChild("SurvivorStats")
        local kw = V(ks, "KillerWins") or 0
        local kl = V(ks, "KillerLosses") or 0
        local sw = V(ss, "SurvivorWins") or 0
        local sl = V(ss, "SurvivorLosses") or 0
        local killerTotal = kw + kl
        local survivorTotal = sw + sl
        local total = killerTotal + survivorTotal
        local _, totalLbl = addKeyRow("总场数", tostring(total), 0.36)
        local _, survTotalLbl = addKeyRow("幸存者总场数", tostring(survivorTotal), 0.5)
        local _, killTotalLbl = addKeyRow("杀手总场数", tostring(killerTotal), 0.44)
        local _, killsLbl = addKeyRow("击杀数", n(V(ks, "Kills")), 0.36)
        local _, swLbl = addKeyRow("幸存者胜利", tostring(sw), 0.46)
        local _, slLbl = addKeyRow("幸存者失败", tostring(sl), 0.46)
        local _, kwLbl = addKeyRow("杀手胜利", tostring(kw), 0.42)
        local _, klLbl = addKeyRow("杀手失败", tostring(kl), 0.42)
        local _, objLbl = addKeyRow("完成地图任务数", n(V(ss, "ObjectivesCompleted")), 0.62)

        local function refreshStats()
            local kw2 = V(ks, "KillerWins") or 0
            local kl2 = V(ks, "KillerLosses") or 0
            local sw2 = V(ss, "SurvivorWins") or 0
            local sl2 = V(ss, "SurvivorLosses") or 0
            setText(totalLbl, tostring(kw2 + kl2 + sw2 + sl2))
            setText(survTotalLbl, tostring(sw2 + sl2))
            setText(killTotalLbl, tostring(kw2 + kl2))
            setText(killsLbl, n(V(ks, "Kills")))
            setText(swLbl, tostring(sw2))
            setText(slLbl, tostring(sl2))
            setText(kwLbl, tostring(kw2))
            setText(klLbl, tostring(kl2))
            setText(objLbl, n(V(ss, "ObjectivesCompleted")))
        end
        local statVals = {
            ks and ks:FindFirstChild("KillerWins"),
            ks and ks:FindFirstChild("KillerLosses"),
            ks and ks:FindFirstChild("Kills"),
            ss and ss:FindFirstChild("SurvivorWins"),
            ss and ss:FindFirstChild("SurvivorLosses"),
            ss and ss:FindFirstChild("ObjectivesCompleted"),
        }
        for i = 1, 6 do watchValue(statVals[i], refreshStats) end
    end)

    for _, tag in ipairs({"Killers", "Survivors"}) do
        local tagName = tag
        makeSection(s, tagName == "Killers" and "杀手等级" or "幸存者等级", nextOrder(), function(addRow, addCharRow)
        local folder = pur and pur:FindFirstChild(tagName)
        if folder then
            local list = {}
            for _, v in ipairs(folder:GetChildren()) do
                local exp = V(v)
                local l, a, bb = lv(exp)
                list[#list + 1] = { name = v.Name, exp = exp or 0, l = l, a = a, bb = bb }
            end
            table.sort(list, function(x, y)
                if x.l ~= y.l then return x.l > y.l end
                if x.exp ~= y.exp then return x.exp > y.exp end
                return x.name < y.name
            end)
            if #list == 0 then addRow("无") end
            for _, it in ipairs(list) do
                local row, lvLbl, infoLbl, fill = addCharRow(zhName(it.name), it.l, it.a, it.bb)
                local val = folder:FindFirstChild(it.name)
                if val and val:IsA("ValueBase") then
                    watchValue(val, function()
                        local exp = tonumber(val.Value) or 0
                        local l2, a2, b2 = lv(exp)
                        setText(lvLbl, "Lv." .. tostring(l2))
                        local pct = (b2 and b2 > 0) and math.clamp(a2 / b2, 0, 1) or 0
                        setText(infoLbl, string.format("  经验 %s / %s  (%d%%)", tostring(a2), tostring(b2 or 0), math.floor(pct * 100 + 0.5)))
                        fill.Size = UDim2.new(pct, 0, 1, 0)
                    end)
                end
            end
        else
            addRow("无")
        end
    end)
    end

    local ec = pd:FindFirstChild("EventCurrency")
    local anyEvent = false
    if ec then
        for _, evFolder in ipairs(ec:GetChildren()) do
            local numbers = {}
            for _, v in ipairs(evFolder:GetChildren()) do
                if v:IsA("NumberValue") then numbers[#numbers + 1] = v end
            end
            if #numbers > 0 then
                anyEvent = true
                local title = EVENT_NAMES[evFolder.Name] or evFolder.Name
                makeSection(s, title .. " 活动", nextOrder(), function(_, _, addKeyRow)
                    local hints = FIELD_HINTS[evFolder.Name] or {}
                    for _, v in ipairs(numbers) do
                        if v.Name == "SnowmanClaimedAt" then
                        else
                            local val = v
                            local _, valLbl = addKeyRow(FIELD_NAMES[val.Name] or val.Name, n(val.Value), 0.36)
                            watchValue(val, function() setText(valLbl, n(val.Value)) end)
                        end
                    end
                end)
            end
        end
    end
    if not anyEvent then
        makeSection(s, "活动", nextOrder(), function(addRow)
            addRow("暂无活动数据")
        end)
    end

    do
        local qs = pd:FindFirstChild("Quests")
        local stv = qs and qs:FindFirstChild("State")
        makeSection(s, "当前任务", nextOrder(), function(_, _, addKeyRow, addQuestRow, _, _, _, _, _, _, clearQuest)
        local function fillQuest()
            local list = {}
            if stv and stv:IsA("StringValue") and stv.Value ~= "" then
                local okd, dec = pcall(function()
                    return game:GetService("HttpService"):JSONDecode(stv.Value)
                end)
                if okd and type(dec) == "table" then
                    local qsList = dec.Quests or dec
                    if type(qsList) == "table" then
                        for _, q in ipairs(qsList) do
                            local objs = {}
                            if type(q.Objectives) == "table" then
                                for _, o in ipairs(q.Objectives) do
                                    local cur = tonumber(o.Current) or 0
                                    local tgt = tonumber(o.Target) or 0
                                    objs[#objs + 1] = {
                                        cur = cur,
                                        tgt = tgt,
                                        desc = questZh(tostring(o.Description or o.Id or "")),
                                        done = o.Completed == true or (tgt > 0 and cur >= tgt),
                                    }
                                end
                            end
                            list[#list + 1] = {
                                name = questZh(tostring(q.DisplayName or q.Name or "?")),
                                done = q.Completed == true,
                                assignedAt = tonumber(q.AssignedAt) or 0,
                                source = tostring(q.Source or ""),
                                objs = objs,
                            }
                        end
                    end
                end
            end

            local eventQuests = {}
            for _, q in ipairs(list) do
                if q.source ~= "" and q.source ~= "CONTRACTS" then
                    eventQuests[#eventQuests + 1] = q
                end
            end
            if #eventQuests == 0 then
                addKeyRow("任务", "无", 0.3)
            else
                local pick, pickAt = nil, -1
                for _, q in ipairs(eventQuests) do
                    if not q.done and (q.assignedAt or 0) > pickAt then
                        pick, pickAt = q, q.assignedAt or 0
                    end
                end
                if not pick then
                    for _, q in ipairs(eventQuests) do
                        if (q.assignedAt or 0) > pickAt then
                            pick, pickAt = q, q.assignedAt or 0
                        end
                    end
                end
                if pick then
                    local totalCur, totalTgt = 0, 0
                    for _, o in ipairs(pick.objs) do
                        totalCur = totalCur + o.cur
                        totalTgt = totalTgt + o.tgt
                    end
                    local status = pick.done and "已完成" or (totalTgt > 0 and string.format("%d/%d", totalCur, totalTgt) or "进行中")
                    addKeyRow(pick.name, status, 0.45)
                    for _, o in ipairs(pick.objs) do
                        addQuestRow(o.desc, o.cur, o.tgt)
                    end
                end
            end
        end
        fillQuest()
        if stv and stv:IsA("ValueBase") then
            watchValue(stv, function()
                clearQuest()
                fillQuest()
            end)
        end
        end)
    end

    makeSection(s, "脚本管理", nextOrder(), function(_, _, _, _, _, _, _, _, addButton)
        addButton("卸载脚本", function()
            local fn = getgenv().__PI_UNINSTALL
            if type(fn) == "function" then pcall(fn) end
        end)
    end)

    finishSections()
    s.Parent = b

    liveConns[#liveConns + 1] = o.Destroying:Connect(function()
        local rg = getgenv().__PI_LIVE_REG
        if type(rg) == "table" and rg[liveKey] then
            for _, c in ipairs(rg[liveKey]) do pcall(function() c:Disconnect() end) end
            rg[liveKey] = nil
        end
        local fm = getgenv().__PI_FADERS
        if type(fm) == "table" then fm[liveKey] = nil end
    end)

    local cb = hf and hf:FindFirstChild("CloseButton")
    if cb then
        local bound = false
        if type(getconnections) == "function" then
            local okc, conns = pcall(getconnections, cb.MouseButton1Click)
            bound = okc and type(conns) == "table" and #conns > 0
        end
        if not bound then
            cb.MouseButton1Click:Connect(function()
                side.Visible = false
            end)
        end
    end

    local okR, errR = pcall(buildRight, o, p, pd, watchValue, setText, watchAttr)
    if not okR then
        warn("[玩家信息] 右侧栏构建失败: " .. tostring(errR))
    end
    local okF, errF = pcall(applyProfileFit, o)
    if not okF then
        warn("[玩家信息] 自适应缩放失败: " .. tostring(errF))
    end
    task.defer(function()
        local okA, errA = pcall(attachProfileFade, o)
        if not okA then
            warn("[玩家信息] 淡入淡出同步失败: " .. tostring(errA))
        end
    end)
    getgenv().__PI_LAST_APPLY_MS = (os.clock() - T0) * 1000
end
getgenv().__PI_APPLY = applyProfile

local function uninstallAll()
    getgenv().__PI_GEN = (getgenv().__PI_GEN or 0) + 1

    if getgenv().__PI_CONN then
        pcall(function() getgenv().__PI_CONN:Disconnect() end)
        getgenv().__PI_CONN = nil
    end

    local stop = getgenv().__PI_STAMINA_STOP
    if type(stop) == "function" then pcall(stop) end
    local watchers = getgenv().__PI_STAMINA_WATCHERS
    if type(watchers) == "table" then
        for _, c in ipairs(watchers) do pcall(function() c:Disconnect() end) end
    end
    getgenv().__PI_STAMINA_WATCHERS = nil
    getgenv().__PI_STAMINA_KICK = nil
    getgenv().__PI_STAMINA_STOP = nil
    getgenv().__PI_STAMINA_DEBUG = nil
    local sp = main:FindFirstChild("Spectate")
    local hud = sp and sp:FindFirstChild("PlayerInfoStamina")
    if hud then hud:Destroy() end
    local hud2 = main:FindFirstChild("PlayerInfoStaminaHUD")
    if hud2 then hud2:Destroy() end

    local fitReg = getgenv().__PI_FIT_REG
    if type(fitReg) == "table" then
        for _, conns in pairs(fitReg) do
            for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
        end
        getgenv().__PI_FIT_REG = nil
    end
    local liveReg = getgenv().__PI_LIVE_REG
    if type(liveReg) == "table" then
        for _, conns in pairs(liveReg) do
            for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
        end
        getgenv().__PI_LIVE_REG = nil
    end
    getgenv().__PI_FADERS = nil
    local pp = main:FindFirstChild("PlayerProfile")
    if pp then
        local right = pp:FindFirstChild("PlayerInfoRight")
        if right then right:Destroy() end
        local left = pp:FindFirstChild("PlayerInfoLeft")
        if left then left:Destroy() end
        local side = pp:FindFirstChild("SideFrame")
        if side then
            local b = side:FindFirstChild("BodyFrame")
            local sc = b and b:FindFirstChild("PlayerInfoScroll")
            if sc then sc:Destroy() end
            side.Visible = false
            side.Position = UDim2.new(1.0143, 0, 0, 0)
            side.AnchorPoint = Vector2.new(0, 0)
        end
        local us = pp:FindFirstChild("PI_FitScale")
        if us then us:Destroy() end
        pp.AnchorPoint = Vector2.new(0.5, 0.5)
        pp.Position = UDim2.new(0.5, 0, 0.5, 0)
    end
    do
        local profMod = R.Modules:FindFirstChild("Utilities")
        profMod = profMod and profMod:FindFirstChild("PlayerList")
        profMod = profMod and profMod:FindFirstChild("Profile")
        local tpl = profMod and profMod:FindFirstChild("PlayerInfo")
        local orig = getgenv().__PI_TPL_ORIG_SIZE
        if tpl and orig then
            tpl.Size = orig
            if pp then pp.Size = orig end
        end
        getgenv().__PI_TPL_ORIG_SIZE = nil
    end

    getgenv().__PI_APPLY = nil
    getgenv().__PI_COLLAPSE = nil
    getgenv().__PI_LAST_APPLY_MS = nil
    getgenv().__PI_STAMINA_SHOW = nil
    getgenv().__PI_STAMINA_LASTERR = nil
    getgenv().__PI_EMOTE_CACHE = nil
    getgenv().__PI_SKIN_CACHE = nil
    getgenv().__PI_STICKER_CACHE = nil
    getgenv().__PI_NAME_CACHE = nil
    getgenv().__PI_MEASURE_CACHE = nil
    getgenv().__PI_LT_MAP = nil
    getgenv().__PI_TR_CACHE = nil
    getgenv().__PI_TRANSLATOR = nil
    getgenv().__PI_PRODUCT_NAME = nil
    getgenv().__PI_BANNER_NAME = nil
    getgenv().__PI_QUEST_PATS_V2 = nil
    getgenv().__PI_UNINSTALL = nil
end
getgenv().__PI_UNINSTALL = uninstallAll

local conn = main.ChildAdded:Connect(function(o)
    if isStale() then return end
    if o.Name ~= "PlayerProfile" then return end
    local _ = MARKER
    local ok, err = pcall(applyProfile, o)
    if not ok then
        warn("[玩家信息] " .. tostring(err))
    end
    local ok2, err2 = pcall(applyProfileFit, o)
    if not ok2 then
        warn("[玩家信息] 自适应缩放失败: " .. tostring(err2))
    end
end)
getgenv().__PI_CONN = conn

local cur = main:FindFirstChild("PlayerProfile")
if cur then
    pcall(applyProfile, cur)
    pcall(applyProfileFit, cur)
end
