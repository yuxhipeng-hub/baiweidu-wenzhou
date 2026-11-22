local State=require("state")
local Atlas=require("atlas")
local Network=require("land_network")
local Quest={}

-- The active objective follows campaign progress, independently of the current map.
function Quest.current(state,tide,watching,reunionStarted,waitingForBell)
  local f=state.worldFlags
  if f.houseBellHung then return "风雨已过，白苇渡平安。",nil,nil,true end
  if State.canAdvance(state) then
    return "回安全屋，在木床旁按 E 休息，进入下一夜。","home","bed"
  end
  if state.night==1 then
    if not state.inventory.bell then
      return "在安全屋桌边按 E 拿取平安铜铃。","home","desk"
    end
    if watching then return "望向对岸灯楼，等阿澜回灯。" end
    if not f.bridgeBellRung then return "去东侧断桥头按 R 摇两下平安铃。","home","bell" end
    if not f.tideShaCalmed then
      return "去旧海闸，引锁潮煞撞石敢当，趁水核露出时攻击。","gate","boss"
    end
    if not f.gateOpened then return "到旧海闸北端按住 E 转动闸轮。","gate","gate" end
    if tide<.90 then return "回断桥头，等石桥露出水面。","home","bell" end
    if reunionStarted then return "在桥中央等阿澜走过来。" end
    return "到石桥中央按 R 摇铃，与阿澜重逢。","home","reunion"
  elseif state.night==2 then
    if f.ahaiRescued then
      return "带阿海到沉船滩南边码头，按 E 坐船回淹水村。","wreck","returnVillage"
    end
    if state.defeated.boss_mist_lantern then return "到沉船滩船骸旁按 E 救下阿海。","wreck","rescue" end
    if not state.inventory.bow and not state.inventory.torch then
      return "到淹水村木屋按 E 拿取猎弓，用它射落雾魅的假灯。","village","bow"
    end
    if not f.reedSignal then return "到白苇荡按 R 摇铃，听清沉船滩水道的回声。","reeds","signal" end
    return "去沉船滩，点火盆或用猎弓打掉假灯，再攻击雾魅。","wreck","boss"
  elseif state.night==3 then
    if not state.defeated.boss_storm_bell then
      return "去旧天后宫，引钟灵撞柱，趁共鸣时攻击。","temple","boss"
    end
    if not f.lighthouseLit then return "从东边的石堤步行去妈祖灯楼，修好防风罩并点灯。","tower","towerLamp" end
    if waitingForBell then return "等阿澜摇完两声铃。","tower","towerLamp" end
    if state.towerFlashes==1 then return "在红灯旁再按一次 E，完成第二次回闪。","tower","towerLamp" end
    return "在红灯旁按 E 回闪两次，回应阿澜。","tower","towerLamp"
  elseif f.seawallSealed then
    return "回安全屋门口按 E 挂回平安铜铃。","home","door"
  end
  return "到外海堤，趁浪隙按住 E 封堵缺口（"..state.sealed.."/3）。","seawall","seawall"
end

-- Route only through connections that can actually be used at this point in the story.
function Quest.nextArea(from,destination,state)
  local queue,seen={{from}}, {[from]=true}
  local function add(area,first)
    if not seen[area] then
      seen[area]=true
      queue[#queue+1]={area,first or area}
    end
  end
  local head=1
  while head<=#queue do
    local area,first=table.unpack(queue[head])
    if area==destination then return first end
    for _,road in ipairs(Network.roads) do
      if Network.open(road,state) then
        if road.a==area then add(road.b,first) end
        if road.b==area then add(road.a,first) end
      end
    end
    for _,ferry in ipairs(Network.ferries) do
      local other=ferry[1]==area and ferry[3] or ferry[3]==area and ferry[1]
      if other then
        if area=="home" then
          add(other,first)
        else
          for _,p in ipairs(Atlas[area].exits) do
            if p.to==other and Quest.ferryOpen(area,p,state) then add(other,first) end
          end
        end
      end
    end
    head=head+1
  end
end

function Quest.ferryBlock(from,p,state)
  local flags=state.worldFlags
  if from=="village" and p.to=="wreck" then
    if state.night<2 then return "今夜先去旧海闸。沉船滩直航会在救回阿海后开放。" end
    if not flags.wreckFerryOpen then
      return flags.ahaiRescued and "到沉船滩南码头，带阿海乘船回村后即可直航。"
        or "雾里还认不清航道。先经盐田去白苇荡，听铃声后去沉船滩救阿海。"
    end
  end
  if from=="reeds" and p.to=="wreck" and not flags.reedSignal then
    return "先在白苇荡按 R 听铃声回响，再乘船去沉船滩。"
  end
  if p.night and state.night<p.night then return "这条路还没通，先完成当晚的目标。" end
  if p.flag and not flags[p.flag] then return "用重锤打开近路。可以回村走北侧主路。" end
end

function Quest.ferryOpen(from,p,state)
  return not Quest.ferryBlock(from,p,state)
end

function Quest.waypoint(area,x,y,destination,state)
  local nextArea=Quest.nextArea(area,destination,state)
  if not nextArea then return end
  local road=Network.nextPoint(area,x,y,nextArea,state)
  if road then return road,12 end
  for _,ferry in ipairs(Network.ferries) do
    if ferry[1]==area and ferry[3]==nextArea then return ferry[2],36 end
    if ferry[3]==area and ferry[1]==nextArea then return ferry[4],36 end
  end
end

function Quest.localPoint(area,id,state,x,y)
  local room=Atlas[area]
  if id=="boss" then return room.encounter,105 end
  if id=="signal" then return end
  if id=="returnVillage" then
    for _,exit in ipairs(room.exits) do
      if exit.to=="village" then return {exit.x,exit.y},32 end
    end
  end
  local memory=state.rooms[area]
  local best,bestDistance
  for i,p in ipairs(room.points) do
    if p.id==id and not (memory and memory.used[i]) then
      local distance=(p.x-x)^2+(p.y-y)^2
      if not bestDistance or distance<bestDistance then best,bestDistance=p,distance end
    end
  end
  if best then return {best.x,best.y},36 end
end

return Quest
