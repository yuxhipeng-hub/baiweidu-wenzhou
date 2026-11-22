-- Routes are directional. The destination rooms and progression locks live in atlas.lua.
local R={}
local dockHalfWidth=19
R.villageDock={322,89}
R.villageBoard={322,67}
R.villageDeck={R.villageDock[1]-dockHalfWidth,R.villageDock[2]-37,dockHalfWidth*2,48}
R.wreckFerry={village={78,324},wreck={326,106},reedsLanding={696,234}}
R.home={
  {157,242,48,"quarry","西坡采石场"},
  {493,308,46,"gate","旧海闸"},
  {R.villageBoard[1],R.villageBoard[2],13,"village","淹水村",arrival={322,77}},
  {932,226,38,"tower","妈祖灯楼"},
}
local links={
  home={quarry={"boardwalk",-1,0},gate={"causeway",.78,.55},
    village={"boat",0,-1,halfWidth=dockHalfWidth,boatWidth=96},tower={"causeway",1,0}},
  quarry={home={"boardwalk",1,0},gate={"causeway",1,.2},granny={"trail",-1,.6}},
  village={home={"boat",-1,-.25},salt={"boat",1,.05},wreck={"boat",-1,.18}},
  gate={home={"causeway",0,-1},cliff={"stairs",1,.65}},
  salt={village={"boat",-1,-.27},reeds={"boardwalk",1,.03}},
  reeds={salt={"boardwalk",-1,0},wreck={"boat",1,.12}},
  wreck={reeds={"boat",.9,-.4},village={"boat",-.26,-1}},
  granny={quarry={"trail",0,-1}},
  cliff={gate={"stairs",0,-1},temple={"stairs",0,1}},
  temple={cliff={"stairs",0,-1},seawall={"causeway",1,.24}},
  tower={home={"causeway",0,-1}},
  seawall={temple={"causeway",-1,-.1}},
}
R.arrivals={
  gate={quarry={106,359,art={"stairs",-1,.1}}},
}
function R.get(from,to)
  return assert(links[from][to],from.." → "..to)
end

local verbs={boat="乘船去",stairs="沿石阶去",drawbridge="过吊桥去",boardwalk="沿栈道去",causeway="沿石堤去",trail="沿山路去"}
function R.label(route,destination)
  return verbs[route[1]].." · "..destination:gsub("^回",""):gsub("^去",""):gsub("^进入",""):gsub("^往","")
    :gsub("^吊桥",""):gsub("^北上",""):gsub("^登",""):gsub("^下山",""):gsub("^下塔","")
end
return R
