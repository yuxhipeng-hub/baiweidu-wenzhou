local Q = {}

Q.floor = {-42.3,-3.8,-39.5,-6.0,-35.6,-6.4,-33.4,-7.6,-28.9,-8.25,-25.5,-7.8,
  -22.8,-6.6,-21.15,-5.0,-18.1,-4.26,-16.18,-2.85,-15.51,-1.92,-15.53,-.31,
  -17.02,1.49,-19.5,3.1,-22.25,4.86,-26.21,5.60,-30.1,6.48,-34.3,7.23,
  -38.9,7.35,-42.05,5.46,-43.05,2.25,-43.2,-.60}
Q.shelf = {-41.95,4.08,-39.93,3.62,-36.5,3.40,-33.25,3.77,-30.14,3.72,
  -28.5,4.66,-27.05,6.14,-27.14,8.21,-27.79,9.48,-28.8,10.68,-31.1,11.33,
  -34.73,11.86,-39.1,11.19,-41.73,9.81,-42.4,7.01}
Q.lookout = {-24.73,8.03,-22.4,7.8,-20.61,8.47,-19.63,9.66,-19.93,11.84,
  -21.04,12.72,-23.46,12.36,-24.70,11.47,-25.15,9.53}
Q.ramp = {-33.75,-31.18,.35,4.25,1.1,2.63}
Q.passage = {-28.42,8.34,-23.85,9.80}
Q.gate = {-26.87,8.22,-25.75,9.94}
Q.artLeft,Q.artWidth = -736,448
Q.border = -15.47

Q.sites = {
  {"ore_west", -34.15,-2.67,1.1,1.22,"采集石料"},
  {"ore_upper",-29.49,5.72,2.63,1.22,"采集石料"},
  {"hammer",   -37.42,6.16,2.63,1.37,"在工棚制作重锤"},
  {"gate",     -27.3,9.04,2.63,1.20,"查看裂纹石"},
  {"seam",     -21.17,11.12,2.63,1.35,"查看旧闸方向"},
}

Q.props = {
  {"quarry-mine",-38.41,2.20,1.1},
  {"quarry-forge",-37.42,6.78,2.63},
  {"quarry-stock",-40.80,7.44,2.63,.77},
  {"quarry-stock",-38.93,-1.47,1.1,.83},
  {"quarry-stock",-20.71,10.11,2.63,.61},
  {"quarry-pine",-40.04,9.57,2.63},
  {"quarry-pine",-30.86,10.03,2.63,.82},
  {"quarry-pine",-22.87,10.77,2.63,.67},
  {"quarry-pine",-42.17,1.30,1.1,.62},
  {"rocks",-23.8,1.08,1.1,1.17},
  {"rocks",-22.68,1.43,1.1,.86},
  {"quarry-stock",-26.40,1.76,1.1,.66},
  {"quarry-crane",-34.43,6.49,2.63,1,.22},
  {"quarry-cart",-36.30,-.24,1.1},
  {"quarry-ore",-35.18,-2.50,1.1,1,nil,"ore_west"},
  {"quarry-ore",-29.34,6.78,2.63,.85,nil,"ore_upper"},
  {"quarry-boulder",-26.22,8.74,2.63,1,nil,"gate"},
}

Q.lanterns = {
  {-17.98,-2.55,1.1},{-23.41,-3.35,1.1},{-27.3,-4.85,1.1},{-33.95,-.94,1.1},
  {-39.5,-3.48,1.1},{-34.0,3.63,2.27},{-30.23,8.18,2.63},{-23.34,8.27,2.63},
}
Q.reeds = {
  {-17.23,-3.28,1.1},{-18.71,-4.13,1.1},{-20.64,-4.92,1.1},{-22.06,-6.22,1.1},
  {-24.12,-7.03,1.1},{-26.71,-7.75,1.1},{-31.52,-7.04,1.1},{-34.11,-6.79,1.1},
  {-37.09,-5.76,1.1},{-40.49,-4.91,1.1},{-42.39,-1.91,1.1},{-41.38,2.51,1.1},
  {-20.37,2.96,1.1},{-21.74,4.46,1.1},{-25.63,4.85,1.1},{-39.24,4.08,2.63},
  {-24.17,1.49,1.1},{-22.07,1.72,1.1},{-28.20,2.14,1.1},
  {-41.49,5.26,2.63},{-40.71,10.11,2.63},{-35.11,11.14,2.63},{-29.20,10.62,2.63},
  {-27.82,6.13,2.63},{-22.1,8.39,2.63},{-20.0,9.93,2.63},{-22.03,11.97,2.63},
}
Q.waterProps = {
  {"floating",-42.9,-5.6},{"lotus",-39.04,-7.05},{"floating",-34.75,-8.0},
  {"lotus",-31.05,-9.22},{"floating",-24.2,-9.01},{"lotus",-19.1,-6.64},
  {"floating",-16.4,3.16},{"lotus",-20.65,5.99},{"floating",-32.04,13.0},
}
Q.waveEdges = {
  {-42.76,-2.69},{-42.6,-4.14},{-40.25,-5.72},{-38.45,-6.41},{-35.52,-6.7},
  {-33.27,-7.91},{-31.80,-8.27},{-28.70,-8.59},{-26.07,-8.21},{-24.19,-7.61},
  {-22.22,-6.31},{-20.76,-5.12},{-18.88,-4.69},{-16.07,-3.09},{-15.13,-1.62},
  {-17.62,2.4},{-19.60,3.8},{-22.2,5.24},{-25.33,5.84},{-42.45,4.69},
}

local solids = {
  {-41.2,2.05,-35.55,3.78,1.1}, {-39.74,6.60,-35.11,8.61,2.63},
  {-41.71,6.92,-39.82,8.12,2.63}, {-39.80,-1.54,-38.05,-.59,1.1},
  {-37.03,-.26,-35.60,.55,1.1}, {-35.91,-2.55,-34.73,-1.61,1.1},
  {-30.16,6.52,-28.62,7.56,2.63}, {-34.9,6.33,-33.82,7.78,2.63},
  {-42.52,1.10,-41.84,1.92,1.1}, {-40.67,9.40,-39.35,10.24,2.63},
  {-31.25,9.97,-30.42,10.75,2.63}, {-23.24,10.64,-22.48,11.46,2.63},
  {-21.35,9.86,-20.28,10.76,2.63},
  {-24.42,.97,-22.19,1.83,1.1}, {-27.10,1.61,-25.93,2.24,1.1},
}

local function inside(x,y,ring)
  local hit,last = false,#ring-1
  for i=1,#ring,2 do
    local ax,ay,bx,by = ring[i],ring[i+1],ring[last],ring[last+1]
    if (ay>y) ~= (by>y) and x<(bx-ax)*(y-ay)/(by-ay)+ax then hit = not hit end
    last=i
  end
  return hit
end

local function inBox(x,y,p)
  return x >= p[1] and y >= p[2] and x <= p[3] and y <= p[4]
end

function Q.heightAt(x,y)
  local a = Q.ramp
  if x >= a[1] and x <= a[2] and y >= a[3] and y <= a[4] then
    return a[5] + (a[6]-a[5])*math.min(10,math.floor((y-a[3])/(a[4]-a[3])*11))/10
  end
  if inside(x,y,Q.shelf) or inside(x,y,Q.lookout) or inBox(x,y,Q.passage) then return 2.63 end
  return 1.1
end

function Q.landAt(x,y)
  return inside(x,y,Q.floor) or inside(x,y,Q.shelf) or inside(x,y,Q.lookout) or inBox(x,y,Q.passage)
end

function Q.walkable(x,y)
  if not Q.landAt(x,y) then return false end
  local level = Q.heightAt(x,y)
  for _, box in ipairs(solids) do
    if math.abs(level-box[5]) < .38 and inBox(x,y,box) then return false end
  end
  for _, p in ipairs(Q.lanterns) do
    if math.abs(x-p[1]) < .18 and math.abs(y-p[2]) < .18 and math.abs(level-p[3]) < .4 then return false end
  end
  return true
end

function Q.interact(state,x,y,level,activate)
  for _, p in ipairs(Q.sites) do
    local name = p[1]
    if not state[name] and math.abs(level-p[4]) < .30 and (x-p[2])^2+(y-p[3])^2 < p[5]^2 then
      local text = name == "gate" and state.hammer and "用重锤打碎裂纹石" or p[6]
      if not activate then return "E  "..text end
      if name == "hammer" then
        if state.ore < 2 then return nil, "工棚需要两份石料。" end
        state.hammer = true
        return nil, "重锤已制作。去上层找裂纹石。"
      elseif name == "gate" then
        if not state.hammer then return nil, "岩石已经裂了，需要重锤。" end
        state.gate = true
        return nil, "裂纹石碎开，高台近路已通。"
      elseif name == "seam" then
        return nil, "石路朝北延伸，这里是旧闸方向的拼接点。"
      end
      state[name],state.ore = true,state.ore+1
      return nil, "采到石料 "..state.ore.." / 2"
    end
  end
end

return Q
