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

-- 星露谷风格分层绘制「锁潮煞」：黑水底座 + 双锈链 + 躯体/水核 + 半扇铁闸
function M.draw(n, effect, b, wx, wy, t, textured)
  local face = (b.dirX or 0) >= 0 and 1 or -1
  local pop = b.pop and b.pop > 0 and (b.pop / .14) or 0
  local bob = math.sin(t * (b.enraged and 7.5 or 4.2)) * 3.2
  local squashX = 1 + pop * .14
  local squashY = 1 - pop * .11
  local tilt = 0

  if b.phase == "windup" then
    bob = -6 + math.sin(t * 28) * 1.6
    squashX, squashY = 1.12, 0.88
  elseif b.phase == "charge" then
    bob = -3
    squashX, squashY = 1.18, 0.86
    tilt = face * 8
  elseif b.phase == "sweepPrep" then
    bob = 5 + math.sin(t * 22) * 1.4
    tilt = -face * 10
  elseif b.phase == "sweep" then
    bob = -2
    tilt = face * 16
  elseif b.phase == "exposed" then
    bob = -8 + math.sin(t * 9) * 1.2
    squashX, squashY = 1.08, 0.90
  end

  local sx, sy = squashX, squashY
  local function p(x, y) return x * sx + tilt * (y / 60), y * sy end

  -- 1. 地面阴影与黑潮水涡（底层）
  local ringR = (b.enraged and 44 or 38) + math.sin(t * 5) * 3
  ellipse(n, 0, 2, ringR * sx, ringR * .42, 16, 0x102230, 170)
  ellipse(n, 0, 4, (ringR - 7) * sx, (ringR - 7) * .36, 14, b.enraged and 0x2a6975 or 0x1f4b57, 195)
  for i = 0, 5 do
    local a = t * (b.enraged and 3.8 or 2.0) + i * math.pi / 3
    local rx, ry = math.cos(a) * (ringR - 4), math.sin(a) * (ringR - 4) * .38 + 4
    n:drawDot(V(rx, ry), b.enraged and 4.2 or 3.2, S.ink(0x88d4d4, 155))
  end

  -- 2. 拖曳锈链（连接躯体与地面）
  local chainDrop = b.phase == "exposed" and 16 or 0
  for _, side in ipairs({-1, 1}) do
    local x0, y0 = p(side * 22, 26 + bob)
    local x1, y1 = side * (34 + chainDrop * .6), 6
    S.line(n, x0, y0, x1, y1, 3.2, 0x3b2a26, 235)
    S.line(n, x0, y0 + 1, x1, y1 + 1, 1.4, 0x8a5b44, 210)
    -- 链环节点
    for k = 1, 3 do
      local u = k / 4
      n:drawDot(V(x0 + (x1 - x0) * u, y0 + (y1 - y0) * u), 2.8, S.ink(0x6e4738, 230))
    end
  end

  if textured then
    if b.phase=="exposed" then
      local x,y=p(face*2,39+bob)
      S.pixelGlow(n,x,y,17,0x55d3c5,58)
      S.pixelGlow(n,x,y,11,0x9ceadd,132)
      S.pixelGlow(n,x,y,7,0xd0fff0,210)
      S.pixel(n,x-2,y,3,4,0xfcfff3)
      S.line(effect,wx-36,wy-4,wx-12,wy+4,2.4,0x5e453b,220)
      S.line(effect,wx+12,wy+4,wx+38,wy-6,2.4,0x5e453b,220)
    end
    return
  end

  -- 3. 黑水躯壳（星露谷像素感厚描边）
  local bodyCol = pop > 0 and 0xdff7f5 or (b.enraged and 0x203b4a or 0x26414f)
  local rimCol = b.enraged and 0x52a8ad or 0x457380
  local bx, by = p(0, 30 + bob)
  ellipse(n, bx, by, 30 * sx, 24 * sy, 14, 0x14222b, 245)
  ellipse(n, bx, by + 2, 26 * sx, 20 * sy, 14, bodyCol, 245)
  ellipse(n, bx - face * 4, by + 7, 16 * sx, 10 * sy, 10, rimCol, 150)

  -- 4. 浅青色水核（核心弱点）
  local coreX, coreY = p(face * 4, 34 + bob)
  if b.phase == "exposed" then
    local pulse = 15 + math.sin(t * 13) * 3.2
    n:drawDot(V(coreX, coreY), pulse + 9, S.ink(0x63ded0, 85))
    n:drawDot(V(coreX, coreY), pulse, S.ink(0xbffef5, 245))
    n:drawDot(V(coreX - 3, coreY + 4), pulse * .42, S.ink(0xffffff, 245))
    -- 地面松落铁链
    S.line(effect, wx - 36, wy - 4, wx - 12, wy + 4, 2.4, 0x5e453b, 220)
    S.line(effect, wx + 12, wy + 4, wx + 38, wy - 6, 2.4, 0x5e453b, 220)
  else
    -- 常态微弱透光
    n:drawDot(V(coreX, coreY), 8.5, S.ink(b.enraged and 0xff8a65 or 0x6ec7bf, 185))
    n:drawDot(V(coreX, coreY), 4.5, S.ink(0xe8fffb, 220))
  end

  -- 5. 半扇生锈铁闸（护甲与武器）
  -- 破防时铁闸向后上方掀翻，露出完整水核
  local gx, gy = p(b.phase == "exposed" and (-face * 24) or (face * 8), (b.phase == "exposed" and 54 or 32) + bob)
  if b.phase == "sweepPrep" then
    gx, gy = p(-face * 18, 48 + bob)
  elseif b.phase == "sweep" then
    gx, gy = p(face * 26, 26 + bob)
  end
  local gw, gh = 34 * sx, 38 * sy
  local xL, yB = gx - gw * .5, gy - gh * .45
  -- 外框深铁色
  rect(n, xL - 2, yB - 2, gw + 4, gh + 4, 0x261d1c, 250)
  -- 铁闸主体（暖锈棕 + 灰铁）
  rect(n, xL, yB, gw, gh, pop > 0 and 0xc2b29b or 0x5a4c49, 250)
  -- 横向铁梁与铆钉
  rect(n, xL + 2, yB + gh * .22, gw - 4, 4, 0x7d5846, 245)
  rect(n, xL + 2, yB + gh * .66, gw - 4, 4, 0x7d5846, 245)
  for k = 0, 2 do
    local rx = xL + 6 + k * (gw - 12) * .5
    n:drawDot(V(rx, yB + gh * .22 + 2), 1.6, S.ink(0xd1a277, 235))
    n:drawDot(V(rx, yB + gh * .66 + 2), 1.6, S.ink(0xd1a277, 235))
  end
  -- 顶部断裂锯齿感
  S.poly(n, {
    {xL, yB + gh}, {xL + gw * .3, yB + gh + 7},
    {xL + gw * .62, yB + gh + 2}, {xL + gw, yB + gh + 8},
    {xL + gw, yB + gh}
  }, 0x473c3a, 250)
  -- 挂在铁闸边的一缕暗绿海草
  S.line(n, xL + gw - 4, yB + gh * .6, xL + gw + 2, yB + 4, 2.2, 0x3b6e56, 225)
  S.line(n, xL + gw - 8, yB + gh * .5, xL + gw - 4, yB + 2, 1.8, 0x4b8768, 210)
end

return M
