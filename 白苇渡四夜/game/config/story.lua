-- lua_skeleton/config_story.lua
-- 《白苇渡》四夜环境参数、真结局标记与头顶飘字配置骨架

local StoryConfig = {}

StoryConfig.Nights = {
    [1] = {
        id = 1,
        title = "第一夜 · 初潮断桥",
        waterLevel = "high_tide",
        weather = "rain_heavy",
        ambientColor = 0xFF1E2D3D,
        hasBell = true,
        hasLantern = false,
        bossId = "boss_tide_sha",
    },
    [2] = {
        id = 2,
        title = "第二夜 · 白雾迷苇",
        waterLevel = "mudflat",
        weather = "thick_fog",
        ambientColor = 0xFF5A646B,
        hasBell = true,
        hasLantern = false,
        bossId = "boss_mist_lantern",
    },
    [3] = {
        id = 3,
        title = "第三夜 · 狂澜易守",
        waterLevel = "storm_surge",
        weather = "typhoon_gust",
        ambientColor = 0xFF2B222C,
        hasBell = false, -- 留在安全屋，玩家提灯北上
        hasLantern = true,
        bossId = "boss_storm_bell",
    },
    [4] = {
        id = 4,
        title = "第四夜 · 海晏千灯",
        waterLevel = "low_tide",
        weather = "dawn_calm",
        ambientColor = 0xFF9E8A72,
        hasBell = true,
        hasLantern = true,
        bossId = nil,
    },
}

StoryConfig.Letters = {
    {
        {title="风雨里的渡口", lines={
            "台风压境，白苇渡涨潮没了石桥。",
            "夜海里，还有最后一条渡船没能进港。",
        }},
        {title="阿澜留下的字条", lines={
            "我去对岸妈祖灯楼点灯引路。",
            "风急别慌，到东侧断桥头摇两下平安铃——",
            "我回你两闪红灯，便知彼此平安。",
            "——阿澜",
        }, signed=true},
    },
    {
        {title="白雾里的渡船", lines={
            "白雾锁了渡口，阿海的渡船卷进了东侧白苇荡。",
            "到白苇荡后按 R 摇铃，循回声寻找沉船滩。",
            "可先到盐田制作驱雾火把，也可带上猎弓。",
        }},
    },
    {
        {title="今晚轮到你守望", lines={
            "阿澜扭伤了脚踝，把平安铜铃留在了安全屋。",
            "今夜换你北上旧天后宫平息古钟，再登灯楼替她回灯。",
        }},
    },
    {
        {title="守到天亮", lines={
            "最后一夜狂澜压堤，全村人都提灯上了北侧外海堤。",
            "去和阿澜、乡亲们一起封住三段缺口，守到天亮。",
        }},
    },
}

StoryConfig.BridgeReply = {
    received="两声平安铃穿过雨幕——对岸灯楼的红灯立刻回闪了两下。她还在塔上守着。",
    next="潮水拦住了去路，去北侧旧海闸开闸退水吧。",
}

-- 真结局（顺风千里）所需民俗护持条件
StoryConfig.TrueEndingKeys = {
    "compassReturned",    -- 第二夜归还阿海父亲的旧罗盘
    "shrineQuarryFixed",  -- 扶正采石场倾倒的妈祖小神龛
    "shrineCliffFixed",   -- 扶正迎风礁崖倾倒的妈祖小神龛
    "towerWindowFixed",   -- 第三夜修好妈祖灯楼顶层防风木窗
}

-- 饥荒式头顶飘字配置（持续 2.2 秒自动淡出）
StoryConfig.FloatingTexts = {
    home_lantern = "灯还亮着，得守好门等她回来。",
    mazu_altar = "妈祖娘娘保佑，今夜风大，护她平安。",
    home_bed = "门前望归灯未灭，缓过气来再出发。",
    broken_bridge_locked = "大潮把桥全淹了……得去北边开旧海闸。",
    bridge_first_ring = "灯楼闪了两下——她听见了，人没事。",
    quarry_high_ring = "灯火晃得厉害……风太大了，得快点开闸。",
    shallow_water = "水漫到脚踝了，还是走木栈道快些。",
    crack_stone_locked = "裂得不浅，旧工具砸不开，得弄把重锤。",
    crack_stone_broken = "开了！从这儿能直接插到旧海闸。",
    fog_fake_lantern = "摇了两下铃，那盏灯怎么不闪？不对劲！",
    night3_no_bell = "平安铃留在阿澜那儿了，今晚换我点亮灯楼。",
    cliff_wind_warning = "风太大了，先躲到礁石后面缓一口气。",
    tower_lit_reply = "听见铃声了——闪两下，告诉她我没事。",
}

return StoryConfig
