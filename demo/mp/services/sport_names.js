// Derived from SDK public docs: docs/{zh,en}/mp/04-enums-and-errors.md (WSSportType)
export const SPORT_NAMES = Object.freeze({
  1: { zh: "GPS散步", en: "GPS Walking" },
  2: { zh: "GPS跑步", en: "GPS Running" },
  3: { zh: "GPS室外骑行", en: "GPS Outdoor Cycling" },
  4: { zh: "GPS越野跑", en: "GPS Trail Running" },
  5: { zh: "GPS徒步", en: "GPS Hiking" },
  6: { zh: "散步", en: "Walking" },
  7: { zh: "长跑", en: "Distance Running" },
  8: { zh: "户外骑行", en: "Outdoor Cycling" },
  9: { zh: "跳绳", en: "Jump Rope" },
  10: { zh: "羽毛球", en: "Badminton" },
  11: { zh: "篮球", en: "Basketball" },
  12: { zh: "足球", en: "Football / Soccer" },
  13: { zh: "游泳", en: "Swimming" },
  14: { zh: "登山", en: "Mountaineering" },
  15: { zh: "网球", en: "Tennis" },
  16: { zh: "橄榄球", en: "Rugby" },
  17: { zh: "高尔夫", en: "Golf" },
  18: { zh: "瑜伽", en: "Yoga" },
  19: { zh: "健身", en: "Fitness" },
  20: { zh: "棒球", en: "Baseball" },
  21: { zh: "椭圆机", en: "Elliptical" },
  22: { zh: "室内骑行", en: "Indoor Cycling" },
  23: { zh: "自由训练", en: "Free Training" },
  24: { zh: "划船机", en: "Rowing Machine" },
  25: { zh: "水球", en: "Water Polo" },
  26: { zh: "水上运动", en: "Water Sports" },
  27: { zh: "桨板冲浪", en: "Paddleboarding" },
  28: { zh: "划船", en: "Boating" },
  29: { zh: "皮划艇", en: "Kayaking" },
  30: { zh: "摩托艇", en: "Powerboating" },
  31: { zh: "蹼泳", en: "Finswimming" },
  32: { zh: "跳水", en: "Diving" },
  33: { zh: "花样游泳", en: "Artistic Swimming" },
  34: { zh: "潜水", en: "Snorkeling / Scuba Diving" },
  35: { zh: "风筝冲浪", en: "Kitesurfing" },
  36: { zh: "开放水域游泳", en: "Open Water Swimming" },
  37: { zh: "攀岩", en: "Rock Climbing" },
  38: { zh: "滑板", en: "Skateboarding" },
  39: { zh: "轮滑", en: "Roller Skating" },
  40: { zh: "跑酷", en: "Parkour" },
  41: { zh: "沙滩车", en: "ATV" },
  42: { zh: "滑翔伞", en: "Paragliding" },
  43: { zh: "铁人三项", en: "Triathlon" },
  44: { zh: "越野跑", en: "Trail Running" },
  45: { zh: "卡巴迪", en: "Kabaddi" },
  46: { zh: "爬楼机", en: "Stair Climber" },
  47: { zh: "爬楼梯", en: "Stair Climbing" },
  48: { zh: "踏步机", en: "Stepper" },
  49: { zh: "核心训练", en: "Core Training" },
  50: { zh: "柔韧训练", en: "Flexibility Training" },
  51: { zh: "普拉提", en: "Pilates" },
  52: { zh: "体操", en: "Gymnastics" },
  53: { zh: "拉伸", en: "Stretching" },
  54: { zh: "力量训练", en: "Strength Training" },
  55: { zh: "交叉训练", en: "Cross Training" },
  56: { zh: "健身操", en: "Aerobics" },
  57: { zh: "体能训练", en: "Physical Training" },
  58: { zh: "墙球", en: "Wall Ball" },
  59: { zh: "哑铃", en: "Dumbbells" },
  60: { zh: "杠铃", en: "Barbell" },
  61: { zh: "硬拉", en: "Deadlift" },
  62: { zh: "上肢训练", en: "Upper Body Training" },
  63: { zh: "仰卧起坐", en: "Sit-ups" },
  64: { zh: "功能性训练", en: "Functional Training" },
  65: { zh: "波比跳", en: "Burpee" },
  66: { zh: "背部训练", en: "Back Training" },
  67: { zh: "下肢训练", en: "Lower Body Training" },
  68: { zh: "腰腹训练", en: "Abs Training" },
  69: { zh: "高强度间歇训练", en: "High-Intensity Interval Training (HIIT)" },
  70: { zh: "室内步行", en: "Indoor Walking" },
  71: { zh: "室内跑步", en: "Indoor Running" },
  72: { zh: "举重", en: "Weightlifting" },
  73: { zh: "广场舞", en: "Square Dancing" },
  74: { zh: "肚皮舞", en: "Belly Dance" },
  75: { zh: "芭蕾舞", en: "Ballet" },
  76: { zh: "尊巴", en: "Zumba" },
  77: { zh: "拉丁舞", en: "Latin Dance" },
  78: { zh: "街舞", en: "Street Dance" },
  79: { zh: "民族舞", en: "Folk Dance" },
  80: { zh: "爵士舞", en: "Jazz Dance" },
  81: { zh: "拳击", en: "Boxing" },
  82: { zh: "摔跤", en: "Wrestling" },
  83: { zh: "武术", en: "Martial Arts" },
  84: { zh: "太极", en: "Tai Chi" },
  85: { zh: "泰拳", en: "Muay Thai" },
  86: { zh: "柔道", en: "Judo" },
  87: { zh: "跆拳道", en: "Taekwondo" },
  88: { zh: "空手道", en: "Karate" },
  89: { zh: "自由搏击", en: "Kickboxing" },
  90: { zh: "击剑", en: "Fencing" },
  91: { zh: "剑术", en: "Kendo" },
  92: { zh: "排球", en: "Volleyball" },
  93: { zh: "垒球", en: "Softball" },
  94: { zh: "曲棍球", en: "Hockey" },
  95: { zh: "乒乓球", en: "Table Tennis" },
  96: { zh: "地板球", en: "Floorball" },
  97: { zh: "手球", en: "Handball" },
  98: { zh: "壁球", en: "Squash" },
  99: { zh: "台球", en: "Billiards" },
  100: { zh: "毽球", en: "Shuttlecock" },
  101: { zh: "沙滩足球", en: "Beach Soccer" },
  102: { zh: "沙滩排球", en: "Beach Volleyball" },
  103: { zh: "藤球", en: "Sepak Takraw" },
  104: { zh: "保龄球", en: "Bowling" },
  105: { zh: "户外滑冰", en: "Outdoor Ice Skating" },
  106: { zh: "冰壶", en: "Curling" },
  107: { zh: "雪上运动", en: "Snow Sports" },
  108: { zh: "雪地摩托", en: "Snowmobile" },
  109: { zh: "冰球", en: "Ice Hockey" },
  110: { zh: "雪车", en: "Bobsleigh" },
  111: { zh: "雪橇", en: "Sledding" },
  112: { zh: "滑雪", en: "Skiing" },
  113: { zh: "射箭", en: "Archery" },
  114: { zh: "飞镖", en: "Darts" },
  115: { zh: "拔河", en: "Tug of War" },
  116: { zh: "呼啦圈", en: "Hula Hoop" },
  117: { zh: "放风筝", en: "Kite Flying" },
  118: { zh: "马术运动", en: "Equestrian" },
  119: { zh: "飞盘", en: "Frisbee" },
  120: { zh: "钓鱼", en: "Fishing" },
  121: { zh: "田径", en: "Athletics" },
  122: { zh: "赛车", en: "Auto Racing" },
  123: { zh: "户外跑步", en: "Outdoor Running" },
  124: { zh: "户外步行", en: "Outdoor Walking" },
  125: { zh: "健身球", en: "Gym Ball" },
  126: { zh: "深蹲训练", en: "Squat Training" },
  127: { zh: "舞蹈", en: "Dance" },
  128: { zh: "竞技", en: "Competitive Sports" },
  129: { zh: "球类", en: "Ball Sports" },
  130: { zh: "健身游戏", en: "Fitness Game" },
  131: { zh: "自由活动", en: "Free Activity" },
  132: { zh: "自由体操", en: "Floor Exercise" },
  133: { zh: "单杠", en: "Horizontal Bar" },
  134: { zh: "双杠", en: "Parallel Bars" },
  135: { zh: "蹦床", en: "Trampoline" },
  136: { zh: "马拉松", en: "Marathon" },
  137: { zh: "俯卧撑", en: "Push-ups" },
  138: { zh: "棒垒球", en: "Baseball / Softball" },
  139: { zh: "赛艇", en: "Rowing" },
  140: { zh: "健走", en: "Brisk Walking" },
  141: { zh: "跑步机", en: "Treadmill" },
  142: { zh: "竞走", en: "Race Walking" },
  143: { zh: "山地骑行", en: "Mountain Biking" },
  144: { zh: "小轮车", en: "BMX" },
  145: { zh: "定向越野", en: "Orienteering" },
  146: { zh: "打猎", en: "Hunting" },
  147: { zh: "越野摩托", en: "Motocross" },
  148: { zh: "动感单车", en: "Spinning Bike" },
  149: { zh: "室内健身", en: "Indoor Fitness" },
  150: { zh: "混合有氧", en: "Mixed Aerobics" },
  151: { zh: "团体操", en: "Group Gymnastics" },
  152: { zh: "踏步训练", en: "Stepping Training" },
  153: { zh: "战绳", en: "Battle Rope" },
  154: { zh: "交际舞", en: "Ballroom Dancing" },
  155: { zh: "嘻哈舞", en: "Hip-Hop Dance" },
  156: { zh: "钢管舞", en: "Pole Dancing" },
  157: { zh: "霹雳舞", en: "Breakdance" },
  158: { zh: "现代舞", en: "Modern Dance" },
  159: { zh: "迪斯科", en: "Disco" },
  160: { zh: "踢踏舞", en: "Tap Dance" },
  161: { zh: "柔术", en: "Jujitsu" },
  162: { zh: "门球", en: "Croquet" },
  163: { zh: "马球", en: "Polo" },
  164: { zh: "躲避球", en: "Dodgeball" },
  165: { zh: "室内足球", en: "Indoor Soccer" },
  166: { zh: "沙包球", en: "Beanbag Toss" },
  167: { zh: "地掷球", en: "Bocce Ball" },
  168: { zh: "回力球", en: "Jai Alai" },
  169: { zh: "龙舟", en: "Dragon Boat" },
  170: { zh: "漂流", en: "Rafting" },
  171: { zh: "滑水", en: "Water Skiing" },
  172: { zh: "双板滑雪", en: "Downhill Skiing (Two Skis)" },
  173: { zh: "单板滑雪", en: "Snowboarding" },
  174: { zh: "高山滑雪", en: "Alpine Skiing" },
  175: { zh: "越野滑雪", en: "Cross-Country Skiing" },
  176: { zh: "定向滑雪", en: "Ski Orienteering" },
  177: { zh: "冬季两项", en: "Biathlon" },
  178: { zh: "室内滑冰", en: "Indoor Ice Skating" },
  179: { zh: "雪鞋健行", en: "Snowshoeing" },
  180: { zh: "踢毽子", en: "Jianzi (Shuttlecock Kicking)" },
  181: { zh: "电子竞技", en: "Esports" },
  182: { zh: "漫步机", en: "Air Walker" },
  183: { zh: "秋千", en: "Swing" },
  184: { zh: "沙狐球", en: "Shuffleboard" },
  185: { zh: "桌上足球", en: "Table Soccer / Foosball" },
  186: { zh: "体感游戏", en: "Motion-Sensing Game" },
  187: { zh: "国际象棋", en: "Chess" },
  188: { zh: "国际跳棋", en: "Checkers / Draughts" },
  189: { zh: "围棋", en: "Go" },
  190: { zh: "桥牌", en: "Bridge" },
  191: { zh: "桌游", en: "Board Game" },
  192: { zh: "爬楼", en: "Climbing Stairs" },
  193: { zh: "驾车", en: "Driving" },
  194: { zh: "坐姿推举", en: "Seated Press" },
  195: { zh: "坐姿胸部推举", en: "Seated Chest Press" },
  196: { zh: "全速跑", en: "Sprint Running" },
  197: { zh: "变速跑", en: "Interval / Variable-Speed Running" },
  198: { zh: "赛场骑行", en: "Track Cycling" },
  199: { zh: "军棋", en: "Luzhanqi (Military Chess)" },
  200: { zh: "麻将", en: "Mahjong" },
  201: { zh: "扑克", en: "Poker" },
  202: { zh: "五子棋", en: "Gomoku / Five in a Row" },
  203: { zh: "中国象棋", en: "Chinese Chess (Xiangqi)" },
  204: { zh: "跳高", en: "High Jump" },
  205: { zh: "跳远", en: "Long Jump" },
  206: { zh: "打陀螺", en: "Spinning Top" },
  207: { zh: "冲浪", en: "Surfing" },
  208: { zh: "壶铃训练", en: "Kettlebell Training" },
  209: { zh: "室内冲浪", en: "Indoor Surfing" },
  210: { zh: "对战游戏", en: "Versus Game" },
  211: { zh: "帆船运动", en: "Sailing" },
  212: { zh: "平板支撑", en: "Plank" },
  213: { zh: "户外徒步", en: "Outdoor Trekking" },
  214: { zh: "泳池游泳", en: "Pool Swimming" },
  215: { zh: "滑板车", en: "Scooter" },
  216: { zh: "综合格斗", en: "Mixed Martial Arts (MMA)" },
  217: { zh: "袋棍球", en: "Lacrosse" },
  218: { zh: "跳伞", en: "Parachuting" },
  219: { zh: "蹦极", en: "Bungee Jumping" },
  220: { zh: "障碍赛", en: "Obstacle Race" },
  221: { zh: "呼吸训练", en: "Breathing Training" },
});

export const ALL_SPORT_CODES = Object.freeze(
  Object.keys(SPORT_NAMES).map((k) => Number(k)).sort((a, b) => a - b),
);

/** 8 built-in sport categories matching Android V2 */
export const SPORT_CATEGORIES = Object.freeze([
  { id: 'all', zh: '全部', en: 'All', icon: '🏅' },
  { id: 'runWalk', zh: '跑走', en: 'Run & Walk', icon: '🏃' },
  { id: 'cycling', zh: '骑行', en: 'Cycling', icon: '🚴' },
  { id: 'ball', zh: '球类', en: 'Ball', icon: '🏀' },
  { id: 'fitness', zh: '健身', en: 'Fitness', icon: '🏋️' },
  { id: 'water', zh: '水上', en: 'Water', icon: '🏊' },
  { id: 'outdoor', zh: '户外', en: 'Outdoor', icon: '🏔️' },
  { id: 'other', zh: '其他', en: 'Other', icon: '⚡' },
]);

export function getSportCategories(locale = 'zh') {
  const en = locale === 'en';
  return SPORT_CATEGORIES.map((c) => ({
    id: c.id,
    icon: c.icon,
    label: en ? c.en : c.zh,
  }));
}

export function sportCategoryAndIcon(code) {
  const zh = SPORT_NAMES[code]?.zh || '';
  if (
    zh.includes('泳') || zh.includes('水') || zh.includes('冲浪') ||
    zh.includes('划船') || zh.includes('皮划艇') || zh.includes('桨板') ||
    zh.includes('帆船') || zh.includes('摩托艇') || zh.includes('潜水') ||
    zh.includes('龙舟') || zh.includes('漂流')
  ) {
    return { category: 'water', icon: '🏊' };
  }
  if (zh.includes('骑行') || zh.includes('单车') || zh.includes('小轮车')) {
    return { category: 'cycling', icon: '🚴' };
  }
  if (zh.includes('跑') || zh.includes('步') || zh.includes('走') || zh.includes('马拉松')) {
    return { category: 'runWalk', icon: (zh.includes('走') || zh.includes('散步') || zh.includes('步行')) ? '🚶' : '🏃' };
  }
  if (zh.includes('羽毛球')) return { category: 'ball', icon: '🏸' };
  if (zh.includes('篮球')) return { category: 'ball', icon: '🏀' };
  if (zh.includes('足球')) return { category: 'ball', icon: '⚽' };
  if (zh.includes('乒乓')) return { category: 'ball', icon: '🏓' };
  if (zh.includes('网球')) return { category: 'ball', icon: '🎾' };
  if (zh.includes('高尔夫')) return { category: 'ball', icon: '⛳' };
  if (zh.includes('球')) return { category: 'ball', icon: '🏐' };
  if (
    zh.includes('登山') || zh.includes('徒步') || zh.includes('攀岩') ||
    zh.includes('越野') || zh.includes('滑雪') || zh.includes('滑板') ||
    zh.includes('轮滑') || zh.includes('跳伞') || zh.includes('蹦极') ||
    zh.includes('铁人') || zh.includes('雪') || zh.includes('滑冰')
  ) {
    return { category: 'outdoor', icon: '🏔️' };
  }
  if (zh.includes('瑜伽') || zh.includes('普拉提')) return { category: 'fitness', icon: '🧘' };
  if (zh.includes('跳绳')) return { category: 'fitness', icon: '🪢' };
  if (zh.includes('拳击') || zh.includes('格斗') || zh.includes('跆拳道') || zh.includes('空手道') || zh.includes('搏击') || zh.includes('泰拳')) {
    return { category: 'fitness', icon: '🥊' };
  }
  if (zh.includes('舞')) return { category: 'fitness', icon: '💃' };
  if (
    zh.includes('训练') || zh.includes('健身') || zh.includes('哑铃') ||
    zh.includes('杠铃') || zh.includes('硬拉') || zh.includes('推举') ||
    zh.includes('划船机') || zh.includes('椭圆机') || zh.includes('踏步') ||
    zh.includes('爬楼') || zh.includes('平板') || zh.includes('拉伸') ||
    zh.includes('操') || zh.includes('呼吸') || zh.includes('俯卧撑') ||
    zh.includes('仰卧起坐') || zh.includes('举重')
  ) {
    return { category: 'fitness', icon: '🏋️' };
  }
  return { category: 'other', icon: '⚡' };
}

export function buildSportPickerItems(supportedSports = [], activeCategory = 'all', locale = 'zh') {
  const en = locale === 'en';
  const source = Array.isArray(supportedSports) && supportedSports.length > 0
    ? supportedSports
    : ALL_SPORT_CODES;
  const items = [];
  for (const code of source) {
    const entry = SPORT_NAMES[code];
    if (!entry && typeof code !== 'number') continue;
    const { category, icon } = sportCategoryAndIcon(code);
    if (activeCategory !== 'all' && category !== activeCategory) continue;
    items.push({
      type: code,
      label: entry ? (en ? entry.en : entry.zh) : String(code),
      category,
      icon,
    });
  }
  return items;
}
