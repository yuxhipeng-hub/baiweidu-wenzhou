local M={}
local story=require("config.story")

function M.new()
  return {
    night=1, hp=100, waterLevel="high_tide", tool="old", sealed=0, towerFlashes=0,
    inventory={bell=false,hammer=false,bow=false,torch=false,lantern=false,stones=0,herbs=0,salt=0},
    worldFlags={},trueEndingFlags={},rooms={},defeated={},offerings={points=0,lastNight=0,spentNight=0},
  }
end
function M.offer(s)
  local o=s.offerings
  if o.lastNight==s.night or o.points>=3 then return false end
  o.points,o.lastNight=o.points+1,s.night
  return true
end
function M.bless(s)
  local o=s.offerings
  if o.points<2 or o.spentNight==s.night or s.night==4 and s.worldFlags.seawallSealed then return false end
  o.points,o.spentNight=o.points-2,s.night
  s.blessed=true
  return true
end
function M.openGate(s)
  local f=s.worldFlags
  if not f.tideShaCalmed or f.gateOpened then return false end
  f.gateOpened,s.waterLevel=true,"draining"
  return true
end
function M.canAdvance(s)
  local f=s.worldFlags
  return (s.night==1 and f.reunited) or (s.night==2 and f.wreckFerryOpen)
    or (s.night==3 and f.towerReplied)
end
function M.advance(s)
  if not M.canAdvance(s) then return false end
  s.night=s.night+1
  s.hp,s.blessed=100,false
  local night=story.Nights[s.night]
  s.inventory.bell,s.inventory.lantern=night.hasBell,night.hasLantern
  s.waterLevel=night.waterLevel
  return true
end
function M.trueEnding(s)
  for _,key in ipairs(story.TrueEndingKeys) do
    if not s.trueEndingFlags[key] then return false end
  end
  return true
end
return M

