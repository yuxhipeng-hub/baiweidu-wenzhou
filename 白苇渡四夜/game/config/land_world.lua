-- Placement is in world XY, with an independent base elevation for each area.
local Route=require("config.routes")
return {
  areas={
    home={0,0,0,"白苇渡"}, quarry={-630,13,2,"采石场"}, granny={-930,670,32,"阿婆屋"},
    gate={107,614,8,"旧海闸"}, cliff={756,1008,39,"迎风礁崖"},
    temple={746,1510,79,"旧天后宫"}, seawall={1545,1695,14,"外海堤"},
    tower={860,397,61,"妈祖灯楼"}, village={1500,48,1,"淹水村"},
    wreck={2540,494,1,"沉船滩"}, salt={2260,-566,0,"盐田渡口"},
    reeds={3090,-485,0,"白苇荡"},
  },
  -- Each end is a previously walkable local anchor. Intermediate points are global XY.
  roads={
    {a="home",b="quarry",from={157,242},to={620,229},width=29,kind="boardwalk",
      bend={{108,244},{48,240},{8,242}}},
    {a="home",b="gate",from={493,308},to={376,87},width=29,kind="causeway",
      bend={{548,330},{592,403},{616,473},{609,550},{560,619},{513,675}}},
    {a="home",b="tower",from={932,226},to={376,91},width=29,kind="causeway",
      bend={{983,231},{1040,268},{1110,329},{1174,398},{1210,454}},gate="tower",
      hint="第三夜平息旧天后宫的钟灵后，才能步行去灯楼。"},
    {a="quarry",b="gate",from={576,330},to={126,357},width=28,kind="causeway",
      bend={{26,350},{77,403},{96,491},{96,585},{109,713},{136,845},{160,933},{187,970}},
      levelEnds={0,120},arrivalReach=130,flag="crackStoneBroken",hint="裂纹石挡路。先采齐四块硬青石，在石工棚制作重锤。"},
    {a="quarry",b="granny",from={39,307},to={368,91},width=29,kind="trail",
      bend={{-661,352},{-690,433},{-678,555},{-631,659},{-585,721}}},
    {a="gate",b="cliff",from={685,385},to={365,82},width=34,kind="stairs",
      bend={{869,1011},{969,1029},{1044,1067}},night=3,
      hint="第三夜才开放礁崖。先完成当前夜晚的目标，再回安全屋休息。"},
    {a="cliff",b="temple",from={380,444},to={374,89},width=33,kind="stairs",
      bend={{1134,1499},{1110,1546}}},
    {a="temple",b="seawall",from={665,351},to={120,182},width=44,kind="causeway",
      bend={{1457,1875},{1518,1878},{1593,1877}},levelEnds={52,69},night=4,
      hint="第四夜才开放外海堤。先完成灯楼回闪，再回安全屋休息。"},
    {a="salt",b="reeds",from={692,332},to={89,198},width=34,kind="boardwalk",
      bend={{2994,-231},{3042,-255},{3117,-291}}},
  },
  -- The same boat interactions and progression conditions remain in config/routes and atlas.
  ferries={
    {"home",Route.villageBoard,"village",{54,200}},
    {"village",{689,350},"salt",{53,189}},
    {"reeds",{702,334},"wreck",Route.wreckFerry.reedsLanding},
    {"village",Route.wreckFerry.village,"wreck",Route.wreckFerry.wreck},
  },
}
