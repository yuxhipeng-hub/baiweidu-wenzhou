-- lua_skeleton/config_entities.lua
-- 《白苇渡》（民俗海煞版）角色、怪物与 Boss 基础数值及动画 Key 契约表

local Entities = {}

Entities.Player = {
    unitScale = 1.0,
    maxHp = 100,
    baseSpeed = 220,
    shallowWaterFactor = 0.65,
    mudFactor = 0.50,
    dodgeDuration = 0.30,
    dodgeCooldown = 0.60,
    anchor = { x = 0.5, y = 0.0 },
    animations = {
        "idle", "walk", "wade", "dodge", "ring_bell",
        "attack_light", "attack_heavy", "bow_aim", "bow_shoot",
        "interact", "hurt", "faint"
    },
}

Entities.Bosses = {
    boss_tide_sha = {
        name = "锁潮煞",
        night = 1,
        unitScale = 2.4,
        maxHp = 300,
        armorDamageMult = 0.35,
        exposedDamageMult = 2.0,
        exposedDuration = 4.0,
        weaknessTrigger = "collide_tag:shigandang",
        animations = {
            "idle", "float_chain", "sweep_prep", "sweep",
            "charge_prep", "charge", "stun_exposed", "recover", "death"
        },
    },
    boss_mist_lantern = {
        name = "迷灯雾魅",
        night = 2,
        unitScale = 2.5,
        maxHp = 340,
        armorDamageMult = 0.35,
        exposedDamageMult = 2.0,
        exposedDuration = 4.0,
        weaknessTrigger = "arrow_hit_lantern_or_brazier_light",
        animations = {
            "idle_float", "lunge_prep", "lunge", "cast_mist",
            "stealth_lantern", "fall_exposed", "hurt", "death"
        },
    },
    boss_storm_bell = {
        name = "惊雷古钟灵",
        night = 3,
        unitScale = 2.8,
        maxHp = 420,
        armorDamageMult = 0.30,
        exposedDamageMult = 2.0,
        exposedDuration = 4.5,
        weaknessTrigger = "collide_tag:temple_pillar_or_hammer_bell",
        animations = {
            "idle_hover", "move_storm", "slam_prep", "slam",
            "bell_wave_prep", "bell_wave", "charge_prep", "charge",
            "resonance_stun", "death"
        },
    },
}

return Entities
