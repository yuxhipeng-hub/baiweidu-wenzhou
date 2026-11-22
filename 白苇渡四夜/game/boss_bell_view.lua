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

-- 星露谷风格分层绘制「惊雷古钟灵」：碎石雷环 + 青铜古钟 + 蓝白电弧 + 共鸣波纹
function M.draw(n, effect, b, wx, wy, t)
  local face = (b.dirX or 0) >= 0 and 1 or -1
  local pop = b.pop and b.pop > 0 and (b.pop / .14) or 0
  local exposed = b.phase == "exposed"
  local pulsing = b.phase == "pulsePrep" or b.phase == "pulse"
  local bob = exposed and 0 or (12 + math.sin(t * (b.enraged and 6.5 or 3.8)) * 4.2)
  local sx = 1 + pop * .14
  local sy = 1 - pop * .11
  local tilt = 0

  if b.phase == "windup" then
    bob = 8 + math.sin(t * 30) * 2
    tilt = -face * 10
    sx, sy = 1.12, 0.90
  elseif b.phase == "charge" then
    bob = 6
    tilt = face * 14
    sx, sy = 1.16, 0.88
  elseif pulsing then
    bob = 14 + math.sin(t * 42) * 2.5
    sx, sy = 1.06, 1.04
  elseif exposed then
    bob = 0
    tilt = face * 18
    sx, sy = 1.08, 0.90
  end

  local function p(x, y) return x * sx + tilt * (y / 55), y * sy + bob end

  -- 1. 地面阴影与悬浮碎石环
  local baseR = (b.enraged and 42 or 36) + math.sin(t * 5) * 2.5
  ellipse(n, 0, 3, baseR * sx, baseR * .38, 16, 0x131a24, 175)
  for i = 0, 5 do
    local a = t * (b.enraged and 4.2 or 2.4) + i * math.pi / 3
    local rx, ry = math.cos(a) * (baseR - 3), math.sin(a) * (baseR - 3) * .36 + 5
    rect(n, rx - 3, ry - 2, 6, 4, (i % 2 == 0) and 0x7c858c or 0x5c646b, 225)
  end

  -- 2. 青铜古钟主体（深描边 + 铜绿钟身 + 钟钮 + 铭文横带）
  local bronzeMain = pop > 0 and 0xeef7e8 or (b.enraged and 0x597d6f or 0x627c6c)
  local bronzeHi   = pop > 0 and 0xffffff or 0x89ab93
  local bronzeDark = 0x222b29

  -- 外轮廓（钟形梯形）
  local x0, y0 = p(-24, 6)
  local x1, y1 = p(24, 6)
  local x2, y2 = p(17, 46)
  local x3, y3 = p(-17, 46)
  S.poly(n, {{x0 - 2, y0 - 2}, {x1 + 2, y1 - 2}, {x2 + 2, y2 + 2}, {x3 - 2, y3 + 2}}, bronzeDark, 250)
  S.poly(n, {{x0, y0}, {x1, y1}, {x2, y2}, {x3, y3}}, bronzeMain, 250)

  -- 高光侧带
  local hx0, hy0 = p(-16, 10)
  local hx1, hy1 = p(-7, 10)
  local hx2, hy2 = p(-5, 42)
  local hx3, hy3 = p(-12, 42)
  S.poly(n, {{hx0, hy0}, {hx1, hy1}, {hx2, hy2}, {hx3, hy3}}, bronzeHi, 165)

  -- 铭文横带与铜铆钉
  for _, h in ipairs({16, 30}) do
    local lx, ly = p(-19 + (h - 10) * .15, h)
    local rx, ry = p(19 - (h - 10) * .15, h)
    S.line(n, lx, ly, rx, ry, 2.4, 0x3b4d45, 240)
    S.line(n, lx, ly + 2, rx, ry + 2, 1.2, 0xa8c29f, 200)
  end

  -- 钟顶蒲牢钟钮
  local kx, ky = p(0, 48)
  rect(n, kx - 8, ky - 2, 16, 8, bronzeDark, 250)
  rect(n, kx - 6, ky, 12, 5, 0x7e9478, 250)

  -- 钟口内腔与钟舌
  local cx, cy = p(0, 8)
  ellipse(n, cx, cy, 21 * sx, 6 * sy, 12, 0x1a2124, 245)
  local clapperCol = (exposed or pulsing) and 0xfff2a6 or 0x9ce8ff
  n:drawDot(V(cx, cy), (exposed or pulsing) and 6.5 or 4.5, S.ink(clapperCol, 240))

  -- 3. 蓝白电弧（狂暴 / 蓄力 / 钟鸣时增强）
  local arcCount = b.enraged and 4 or (b.phase == "windup" or pulsing) and 3 or 1
  if not exposed then
    for i = 1, arcCount do
      local a = t * 7.5 + i * 2.1
      local ax, ay = p(math.cos(a) * 24, 24 + math.sin(a * 1.4) * 14)
      local bx, by = p(math.cos(a + .7) * 28, 26 + math.cos(a * 1.2) * 14)
      local mx, my = (ax + bx) * .5 + math.sin(t * 35 + i) * 5, (ay + by) * .5 + math.cos(t * 31 + i) * 5
      S.line(n, ax, ay, mx, my, 1.8, 0xa8f0ff, 225)
      S.line(n, mx, my, bx, by, 1.8, 0xe8fbff, 235)
    end
  end

  -- 4. 破防共鸣态（钟身裂光 + 地面金青共鸣波纹）
  if exposed then
    local gR = 16 + math.sin(t * 14) * 3.5
    local gx, gy = p(0, 26)
    n:drawDot(V(gx, gy), gR + 8, S.ink(0x8ae8d8, 85))
    n:drawDot(V(gx, gy), gR * .7, S.ink(0xfff4bd, 230))
    local ring = 24 + (t * 48) % 28
    local alpha = math.floor(math.max(30, 210 - (ring - 24) * 6))
    for i = 0, 11 do
      local a1, a2 = i * math.pi / 6, (i + 1) * math.pi / 6
      S.line(effect, wx + math.cos(a1) * ring, wy + math.sin(a1) * ring * .6,
        wx + math.cos(a2) * ring, wy + math.sin(a2) * ring * .6, 1.8, 0xffe394, alpha)
    end
  end
end

return M
