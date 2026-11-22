local R=require("reference_map")
local home=R.authored.home
local function point(x,y,radius)
  local u,v=R.xy("home",x,y)
  return {u,v,radius}
end
local lanterns,reeds={},{}
for _,p in ipairs(home.lanterns) do
  lanterns[#lanterns+1]=point(p[1],p[2],24)
end
for _,p in ipairs(home.reeds) do
  reeds[#reeds+1]=point(p[1],p[2])
end

return {
  id="map_01_safehouse_bridge",
  spawn=point(-4.37,-3.62),
  house=point(-6.05,-.64),
  tower=point(20.8,-1.11),
  towerLight=point(20.8,-1.11),
  door=point(-6.05,-1.07,25),
  bell=point(8.68,-2.17,36),
  reunion=point(13.96,-2.17,37),
  bridge={start=587,finish=741,y=205,width=37,segments=9},
  damp={587,205,154,37},
  lanterns=lanterns,
  reeds=reeds,
}
