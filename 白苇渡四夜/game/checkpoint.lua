local Dora=require("Dora")
local json=require("json")
local State=require("state")
local C={}
local filename=Dora.Path(Dora.Content.writablePath,"baiweidu-save-v1.json")

local function mapKeys(value)
  local out={}
  for k,v in pairs(type(value)=="table" and value or {}) do out["i"..tostring(k)]=v end
  return out
end
local function restoreKeys(value)
  local out={}
  for k,v in pairs(type(value)=="table" and value or {}) do
    local index=type(k)=="string" and tonumber(k:match("^i(%d+)$"))
    if index then out[index]=v end
  end
  return out
end

function C.write(state)
  local rooms={}
  for key,value in pairs(state.rooms) do
    rooms[key]={used=mapKeys(value.used),fire=mapKeys(value.fire),pillar=mapKeys(value.pillar)}
  end
  return Dora.Content:save(filename,json.encode({
    version=1,night=state.night,inventory=state.inventory,worldFlags=state.worldFlags,
    trueEndingFlags=state.trueEndingFlags,rooms=rooms,defeated=state.defeated,offerings=state.offerings,
    sealed=state.sealed,towerFlashes=state.towerFlashes,
  }))
end

function C.read()
  if not Dora.Content:exist(filename) then return end
  local ok,data=pcall(json.decode,Dora.Content:load(filename))
  if not ok or type(data)~="table" or data.version~=1
      or type(data.night)~="number" or data.night%1~=0 or data.night<1 or data.night>4 then return end
  local state=State.new()
  state.night=data.night
  for _,key in ipairs({"inventory","worldFlags","trueEndingFlags","defeated","offerings"}) do
    if type(data[key])=="table" then
      for k,v in pairs(data[key]) do
        if type(v)=="boolean" or type(v)=="number" then state[key][k]=v end
      end
    end
  end
  if state.worldFlags.bridgeShortcutDown then state.worldFlags.wreckFerryOpen=true end
  state.worldFlags.bridgeShortcutDown=nil
  state.sealed=math.floor(math.max(0,math.min(3,tonumber(data.sealed) or 0)))
  state.towerFlashes=math.floor(math.max(0,math.min(2,tonumber(data.towerFlashes) or 0)))
  for key,val in pairs(type(data.rooms)=="table" and data.rooms or {}) do
    if type(val)=="table" then
      state.rooms[key]={used=restoreKeys(val.used),fire=restoreKeys(val.fire),pillar=restoreKeys(val.pillar)}
    end
  end
  if state.night==3 then state.inventory.bell=false; state.inventory.lantern=true end
  return state
end

return C

