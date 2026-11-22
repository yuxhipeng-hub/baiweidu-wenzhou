-- Coordinates are world units. Z is visible height above the current shoreline.
local function exit(x,y,to,label,night,flag)
  return {x=x,y=y,to=to,label=label,night=night,flag=flag}
end
local function point(id,x,y,label)
  return {id=id,x=x,y=y,label=label}
end
local A={}
local Reference=require("reference_map")
local docks=require("config.routes").wreckFerry
local function quarryPoint(id,x,y,label)
  local u,v=Reference.xy("quarry",x,y)
  return point(id,u,v,label)
end
local quarryBoulder=point("boulder",533,290,"裂纹石")
A.quarry={
  title="西坡 · 采石场", id="map_02_quarry", shape="cliff", rise=0, start={609,229},
  exits={exit(620,229,"home","回白苇渡"),exit(576,330,"gate","裂纹石近道",1,"crackStoneBroken"),
    exit(39,307,"granny","守塔阿婆屋")},
  boulderFoot={quarryBoulder.x-17,quarryBoulder.y-5,34,12},
  points={quarryPoint("ore",-35.18,-2.50,"硬青石"),quarryPoint("ore",-38.93,-1.47,"硬青石"),
    quarryPoint("ore",-29.34,6.78,"硬青石"),quarryPoint("ore",-38.85,8.75,"硬青石"),
    quarryPoint("hammer",-37.42,6.16,"石工棚 · 制重锤"),quarryBoulder,
    quarryPoint("shrineQuarry",-28.4,7.95,"扶正倾倒的神龛")},
}
A.village={
  title="东岸 · 淹水村", id="map_03_flooded_village", shape="village", rise=10,start={103,199},
  exits={exit(54,200,"home","回白苇渡"),exit(689,350,"salt","去盐田渡口",2),
    exit(docks.village[1],docks.village[2],"wreck","去沉船滩",2,"wreckFerryOpen")},
  points={point("bow",254,275,"老陈头木屋 · 取猎弓"),point("herbs",453,160,"草药晾架"),
    point("salt",532,273,"粗海盐"),point("torch",357,340,"老陈头 · 驱雾火把"),point("ahai",633,185,"渡船 · 阿海")},
}
A.gate={
  title="北侧 · 旧海闸",id="map_04_old_seagate",shape="gate",rise=27,start={376,95},
  exits={exit(377,52,"home","回白苇渡"),exit(690,388,"cliff","北上迎风礁崖",3)},
  points={point("gate",377,381,"转动旧闸轮")},
  boss="boss_tide_sha", encounter={381,294}, cover={{246,235},{517,235}},
}
A.salt={
  title="东南 · 盐田渡口",id="map_06_salt_field_dock",shape="salt",rise=7,start={105,189},
  exits={exit(53,189,"village","回淹水村"),exit(708,334,"reeds","进入白苇荡")},
  points={point("salt",273,170,"盐堆"),point("herbs",483,227,"干艾草"),point("torch",220,315,"行灯棚 · 制火把"),
    point("brazier",609,289,"点燃渡口火盆")},
}
A.reeds={
  title="东侧 · 白苇荡",id="map_07_white_reed_marsh",shape="reeds",rise=5,start={102,197},
  exits={exit(51,198,"salt","回盐田"),exit(702,334,"wreck","往沉船滩")},
  points={point("brazier",322,245,"点燃岔口火盆"),point("compass",554,120,"鱼排缆桩 · 旧罗盘")},
  obstacles={{210,275,48,116},{434,103,50,173},{567,255,28,112}},
}
A.wreck={
  title="东湾 · 沉船滩",id="map_08_shipwreck_shoal",shape="wreck",rise=4,start={100,185},
  exits={exit(docks.reedsLanding[1],docks.reedsLanding[2],"reeds","回白苇荡"),
    exit(docks.wreck[1],docks.wreck[2],"village","回淹水村")},
  points={point("brazier",240,178,"点燃西侧火盆"),point("brazier",532,178,"点燃东侧火盆"),
    point("brazier",391,354,"点燃北侧火盆"),point("rescue",552,357,"救下阿海")},
  boss="boss_mist_lantern",encounter={382,284},cover={{374,242}},
}
A.granny={
  title="西坡 · 守塔阿婆屋",id="map_09_west_cliff_granny",shape="cliff",rise=30,start={368,114},
  exits={exit(368,61,"quarry","回采石场")},points={point("granny",375,291,"阿婆的窗")},
}
A.cliff={
  title="正北 · 迎风礁崖",id="map_10_windswept_cliff",shape="cliff",rise=58,start={365,90},
  exits={exit(365,53,"gate","回旧海闸"),exit(381,449,"temple","登旧天后宫")},
  points={point("shrineCliff",565,279,"扶正倾倒的神龛"),point("boulder",381,357,"风化落石")},
  cover={{262,204},{515,277},{296,367}},
}
A.temple={
  title="正北 · 旧天后宫",id="map_11_old_mazu_temple",shape="temple",rise=75,start={374,99},
  exits={exit(374,52,"cliff","下山回旧海闸"),exit(688,376,"seawall","北外海堤",4)},
  points={point("temple",380,375,"天后宫旧香炉")}, boss="boss_storm_bell",encounter={380,277},
  cover={{239,195},{518,195},{250,329},{514,329}},
}
A.tower={
  title="东南 · 妈祖灯楼顶层",id="map_12_lighthouse_top",shape="tower",rise=110,start={376,106},
  exits={exit(376,59,"home","下塔回白苇渡")},
  points={point("towerLamp",367,286,"修复防风罩与红灯"),point("towerWindow",528,329,"修好防风木窗")},
}
A.seawall={
  title="正北 · 外海堤",id="map_13_outer_seawall",shape="seawall",rise=38,start={104,185},
  exits={exit(56,184,"temple","回旧天后宫")},
  points={point("seawall",278,268,"堵住西段缺口"),point("seawall",414,271,"堵住中央缺口"),
    point("seawall",541,268,"堵住东段缺口")},
}
for key,room in pairs(A) do room.key=key end
return A

