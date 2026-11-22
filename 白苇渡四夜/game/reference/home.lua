local Quarry = require("reference.quarry")
local Map = {quarry = Quarry}

Map.width, Map.height = 640, 360
Map.scale, Map.centerX, Map.centerY = 14.5, 5.6, 3.2
Map.row, Map.level = 10.8, 12
Map.left, Map.right = Quarry.artLeft, Map.width/2
Map.spawn = {-4.37, -3.62}
Map.bell = {8.68, -2.17, 1.10, id = "home_bridge_bell"}
Map.reunion = {20.35, -2.56, 1.04, id = "bridge_reunion"}
Map.exits = {
  {x = 2.36, y = 13.85, direction = "北", region = "旧闸"},
  {x = -4.10, y = -7.4, direction = "南", region = "渡口外环"},
}

local shores = {
  {-12.2,-4.9,-11.4,-6.4,-8.9,-7.0,-6.1,-7.3,-5.4,-8.2,-3.0,-8.0,-1.9,-6.5,
   1.1,-5.8,1.8,-4.1,2.9,-3.5,3.1,-1.1,2.9,1.8,3.2,4.0,2.7,6.9,-.9,7.8,-4.1,7.7,
   -7.8,7.1,-9,6.3,-11,5.3,-11.8,2.2,-12.5,.3,-12.4,-2.2},
  {-.27,6.15,2.8,6.15,4.3,7.1,6.4,8.2,6.9,10.8,5.5,13.7,3.4,14.8,.5,14.7,
   -2,13.6,-2.7,11.2,-2.6,8.9,-1.8,7.3},
  {16.5,-3.9,17.7,-5,20.8,-5.1,23.1,-3.9,23.8,-2,23,1.5,21.4,2.5,18.5,2.25,17,1.5,16.45,-.6},
}

local footprints = {
  {-9.60,-.50,-2.46,4.98}, -- house walls and foundation
  {19.28,-1.48,22.37,1.62}, -- tower foundation
  {-10.55,1.70,-9.83,2.43}, -- willow trunk
  {-9.99,-1.70,-8.21,-.73}, -- crates
  {-3.12,-5.65,-2.43,-4.92},
  {2.50,9.75,3.30,10.56},
  {21.52,-2.53,22.23,-1.79},
  {-8.71,-5.72,-6.01,-5.52},
  {-11.47,1.59,-10.40,2.41},
  {-11.04,-5.04,-9.96,-4.25},
  {4.14,.93,5.07,1.72},
  {3.95,11.18,4.86,12.02},
  {22.20,-3.10,23.04,-2.17},
  {-1.25,10.83,1.64,12.41}, -- north pavilion
}

Map.props = {
  {"house",-6.05,-.64,1}, {"tower",20.8,-1.11,1.04}, {"pavilion",.18,10.84,2.45},
  {"willow",-10.18,1.92,1}, {"crates",-9.11,-1.63,1,.72}, {"crates",-2.79,-5.61,1,.69},
  {"crates",2.89,9.82,2.45,.78}, {"crates",21.88,-2.47,1.04,.75},
  {"rocks",-10.5,-4.84,1,.78}, {"rocks",-10.79,1.83,1,.64}, {"rocks",4.67,1.10,1,.64},
  {"rocks",4.44,11.23,2.45,.69}, {"rocks",22.56,-2.86,1.04,.72},
}

Map.lanterns = {
  {-11.18,-2.64,1}, {-6.94,-3.27,1}, {-2.97,-3.92,1}, {2.50,-3.22,1},
  {4.76,-3.10,1.1}, {8.84,-3.11,1.1}, {-.14,4.46,1.8},
  {3.0,7.71,2.45}, {2.65,12.91,2.45}, {17.65,-3.38,1.04}, {22.10,-2.91,1.04}
}

Map.reeds = {
  {-11.42,-4.52,1}, {-10.64,-6.19,1}, {-9.63,-6.58,1}, {-8.27,-6.81,1},
  {-6.08,-7.21,1}, {-5.32,-7.84,1}, {-3.32,-7.67,1}, {-2.74,-6.38,1},
  {-1.68,-5.97,1}, {-.74,-5.68,1}, {.56,-5.31,1}, {1.34,-4.87,1},
  {1.54,-4.02,1}, {2.27,-3.49,1}, {3.10,.86,1}, {5.45,2.75,1}, {2.78,5.27,1},
  {-.79,5.03,1}, {-1.74,6.87,1}, {-5.10,7.02,1}, {-8.37,6.05,1}, {-11.02,3.74,1},
  {-11.65,1.07,1}, {-2.26,10.45,2.45}, {-1.62,12.51,2.45}, {.33,14.07,2.45},
  {4.21,13.91,2.45}, {6.08,9.76,2.45}, {4.81,8.22,2.45},
  {17.13,-.31,1.04}, {18.57,-4.31,1.04}, {19.59,-4.63,1.04}, {22.32,-4.09,1.04},
  {22.96,-2.91,1.04}, {22.32,1.41,1.04}, {20.84,2.16,1.04},
}

function Map.project(x, y, z)
  return (x-Map.centerX)*Map.scale, (y-Map.centerY)*Map.row+z*Map.level
end

function Map.order(y)
  return -math.floor(y * 120)
end

local function inside(x, y, ring)
  local hit = false
  local last = #ring - 1
  for i = 1, #ring, 2 do
    local ax, ay, bx, by = ring[i], ring[i+1], ring[last], ring[last+1]
    if (ay > y) ~= (by > y) and x < (bx-ax)*(y-ay)/(by-ay)+ax then hit = not hit end
    last = i
  end
  return hit
end

local function onStairs(x, y)
  return x >= .07 and x <= 2.60 and y >= 2.33 and y <= 6.57
end

function Map.heightAt(x, y)
  if x < Quarry.border then return Quarry.heightAt(x,y) end
  if onStairs(x, y) then
    return math.min(2.45, 1.12 + (1 + math.floor((y - 2.33) / .46)) * .148)
  end
  -- Blend the foot of the stair into the low road on its eastern side.
  if x > 2.60 and x < 3.65 and y >= 2.33 and y < 4.1 then
    local stair = 1.12 + (1 + math.floor((y - 2.33) / .46)) * .148
    local blend = (3.65-x)/1.05 * math.min(1,(4.1-y)/.6)
    return 1 + (stair-1)*blend
  end
  if inside(x, y, shores[2]) then return 2.45 end
  if x >= 2.05 and x < 9.6 and math.abs(y + 2.17) <= 1.04 then return 1.10 end
  if x > 16.7 and x < 22 and math.abs(y + 2.17) <= 1.05 then return 1.04 end
  if x >= 9.35 and x <= 16.7 and math.abs(y + 2.17) <= .98 then return 1.12 end
  if x <= -11.6 and x >= -16 and math.abs(y + 1.2) <= 1.1 then return 1.10 end
  return 1
end

local function solidFree(x, y)
  for _, p in ipairs(footprints) do
    if x > p[1] and y > p[2] and x < p[3] and y < p[4] then return false end
  end
  for _, p in ipairs(Map.lanterns) do
    if math.abs(x-p[1]) < .18 and math.abs(y-p[2]) < .18 then return false end
  end
  return true
end

Map.shores=shores
Map.solidFree=solidFree

function Map.landAt(x,y)
  return inside(x,y,shores[1]) or inside(x,y,shores[2]) or inside(x,y,shores[3])
    or (x>=2.05 and x<=9.81 and math.abs(y+2.17)<.88)
end

local function walkable(x, y, open, quarryOpen)
  if x < Quarry.border then
    return Quarry.walkable(x,y,quarryOpen) or (x >= -15.93 and math.abs(y+1.20) < .94)
  end
  return solidFree(x, y) and (
    inside(x, y, shores[1]) or inside(x, y, shores[2]) or inside(x, y, shores[3])
    or (x >= -15.93 and x <= -11.45 and math.abs(y + 1.20) < .94)
    or (x >= 2.05 and x <= 9.81 and math.abs(y + 2.17) < .88)
    or (open and x >= 9.20 and x <= 16.84 and math.abs(y + 2.17) < .91))
end

local foot = {{0,0},{-.25,0},{.25,0},{0,-.19},{0,.19}}

function Map.canWalk(x, y, open, quarryOpen)
  for _, p in ipairs(foot) do
    if not walkable(x + p[1], y + p[2], open, quarryOpen) then return false end
  end
  return true
end

function Map.canStep(x, y, nx, ny, open, quarryOpen)
  return Map.canWalk(nx, ny, open, quarryOpen) and math.abs(Map.heightAt(nx, ny) - Map.heightAt(x, y)) <= .42
end

return Map
