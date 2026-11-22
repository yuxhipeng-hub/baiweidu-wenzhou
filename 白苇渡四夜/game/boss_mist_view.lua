local Dora = require("Dora")
local S = require("scenery")
local V = Dora.Vec2

local M = {}

local function rect(n, x, y, w, h, c, a)
  S.poly(n, {{x, y}, {x + w, y}, {x + w, y + h}, {x, y + h}}, c, a)
end

local function ellipse(n, cx, cy, rx, ry, segs, col, alpha)
  local pts = {}
  for i = 0, segs - 1 do
    local a = i * math.pi * 2 / segs
    pts[#pts + 1] = {cx + math.cos(a) * rx, cy + math.sin(a) * ry}
  end
  S.poly(n, pts, col, alpha)
end

-- 星露谷风格分层绘制「迷灯雾魅」：黑雾底座 + 断渔网 + 破红马灯（核心弱点）
function M.draw(n, effect, b, wx, wy, t)
  local face = (b.dirX or 0) >= 0 and 1 or -1
  local pop = b.pop and b.pop > 0 and (b.pop / .14) or 0
  local hidden = b.phase == "hidden"
  local exposed = b.phase == "exposed"
  local bob = math.sin(t * (b.enraged and 6.2 or 3.6)) * 4.5
  local sx = 1 + pop * .14
  local sy = 1 - pop * .10
  local tilt = 0

  if b.phase == "windup" then
    bob = -4 + math.sin(t * 26) * 1.8
    sx, sy = 1.14, 0.88
  elseif b.phase == "charge" then
    bob = 2
    sx, sy = 1.20, 0.84
    tilt = face * 10
  elseif exposed then
    bob = -14
    sx, sy = 1.06, 0.92
  end

  local mistAlpha = hidden and 52 or (exposed and 65 or 215)

  -- 1. 底层黑雾团与漂浮幽影
  local baseR = (b.enraged and 40 or 34) + math.sin(t * 4.5) * 3
  ellipse(n, 0, 4, baseR * sx, baseR * .40, 14, 0x121924, math.floor(mistAlpha * .75))
  for i = 0, 4 do
    local a = t * (b.enraged and 2.8 or 1.6) + i * math.pi * 2 / 5
    local mx = math.cos(a) * (16 + (i % 2) * 8)
    local my = 24 + bob + math.sin(a * 1.3) * 8
    ellipse(n, mx, my, (15 + (i % 3) * 4) * sx, (12 + (i % 2) * 3) * sy, 10,
      pop > 0 and 0xdbe7ea or (b.enraged and 0x202b3b or 0x1c2633), mistAlpha)
  end

  -- 2. 破旧断渔网与垂落绳结（非潜行或微弱可见）
  if not hidden then
    local netA = exposed and 95 or 205
    for k = -2, 2 do
      local x0 = k * 8 + tilt * .3
      local y0 = 36 + bob
      local sway = math.sin(t * 4 + k) * 4
      S.line(n, x0, y0, x0 + sway, 10 + (k % 2) * 4, 1.4, 0x57616b, netA)
    end
    for r = 1, 3 do
      local ry = 14 + r * 7 + bob * .6
      S.line(n, -18, ry, 18, ry + math.sin(t * 3 + r) * 2, 1.1, 0x46515c, math.floor(netA * .85))
    end
  end

  -- 3. 核心：破红马灯（潜行时最醒目的假红灯；破防时坠落地面发光）
  local lx = exposed and (face * 6) or (face * 12 + math.sin(t * 3.2) * 3)
  local ly = exposed and 12 or (42 + bob)
  local flicker = .82 + .18 * math.sin(t * 14)

  -- 红灯光晕
  local glowR = exposed and (22 + math.sin(t * 12) * 3) or (hidden and 20 or 16)
  n:drawDot(V(lx, ly), glowR + 8, S.ink(exposed and 0xffa65c or 0xd9483b, math.floor((exposed and 95 or 72) * flicker)))
  n:drawDot(V(lx, ly), glowR, S.ink(exposed and 0xffd28a or 0xff5a45, math.floor((exposed and 155 or 115) * flicker)))

  -- 马灯灯身（星露谷像素感深描边 + 暖红灯芯）
  rect(n, lx - 7, ly - 9, 14, 18, 0x261a1c, 250)
  rect(n, lx - 5, ly - 7, 10, 14, 0x6e322e, 250)
  -- 灯罩暖红玻璃
  rect(n, lx - 4, ly - 5, 8, 10, exposed and 0xffe49e or 0xf25b44, 250)
  n:drawDot(V(lx, ly), exposed and 3.8 or 2.8, S.ink(0xfff7d6, 245))
  -- 灯顶盖与提环
  rect(n, lx - 6, ly + 8, 12, 3, 0x3b2c2a, 250)
  S.line(n, lx - 3, ly + 11, lx, ly + 15, 1.4, 0x7d6558, 235)
  S.line(n, lx + 3, ly + 11, lx, ly + 15, 1.4, 0x7d6558, 235)

  -- 半血狂雾：额外两盏虚影鬼火环绕
  if b.enraged and not exposed then
    for i = 0, 1 do
      local ga = t * 3.4 + i * math.pi
      local gx, gy = math.cos(ga) * 30, 34 + bob + math.sin(ga) * 12
      n:drawDot(V(gx, gy), 7, S.ink(0xe04f3e, 95))
      n:drawDot(V(gx, gy), 3.2, S.ink(0xffb580, 215))
    end
  end

  -- 破防时地面散落光点与提示环
  if exposed then
    local ring = 20 + math.sin(t * 10) * 3
    for i = 0, 11 do
      local a1, a2 = i * math.pi / 6, (i + 1) * math.pi / 6
      S.line(effect, wx + math.cos(a1) * ring, wy + math.sin(a1) * ring * .6,
        wx + math.cos(a2) * ring, wy + math.sin(a2) * ring * .6, 1.6, 0xffd28a, 185)
    end
  end
end

return M
