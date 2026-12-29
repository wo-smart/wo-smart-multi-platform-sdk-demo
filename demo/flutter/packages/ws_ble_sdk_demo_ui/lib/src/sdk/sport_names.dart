import 'display_labels.dart';

// Derived from SDK public docs: docs/{zh,en}/flutter/04-enums-and-errors.md (WSSportType)
const Map<int, (String, String)> kSportNames = {
  1: ("GPS散步", "GPS Walking"),
  2: ("GPS跑步", "GPS Running"),
  3: ("GPS室外骑行", "GPS Outdoor Cycling"),
  4: ("GPS越野跑", "GPS Trail Running"),
  5: ("GPS徒步", "GPS Hiking"),
  6: ("散步", "Walking"),
  7: ("长跑", "Distance Running"),
  8: ("户外骑行", "Outdoor Cycling"),
  9: ("跳绳", "Jump Rope"),
  10: ("羽毛球", "Badminton"),
  11: ("篮球", "Basketball"),
  12: ("足球", "Football / Soccer"),
  13: ("游泳", "Swimming"),
  14: ("登山", "Mountaineering"),
  15: ("网球", "Tennis"),
  16: ("橄榄球", "Rugby"),
  17: ("高尔夫", "Golf"),
  18: ("瑜伽", "Yoga"),
  19: ("健身", "Fitness"),
  20: ("棒球", "Baseball"),
  21: ("椭圆机", "Elliptical"),
  22: ("室内骑行", "Indoor Cycling"),
  23: ("自由训练", "Free Training"),
  24: ("划船机", "Rowing Machine"),
  25: ("水球", "Water Polo"),
  26: ("水上运动", "Water Sports"),
  27: ("桨板冲浪", "Paddleboarding"),
  28: ("划船", "Boating"),
  29: ("皮划艇", "Kayaking"),
  30: ("摩托艇", "Powerboating"),
  31: ("蹼泳", "Finswimming"),
  32: ("跳水", "Diving"),
  33: ("花样游泳", "Artistic Swimming"),
  34: ("潜水", "Snorkeling / Scuba Diving"),
  35: ("风筝冲浪", "Kitesurfing"),
  36: ("开放水域游泳", "Open Water Swimming"),
  37: ("攀岩", "Rock Climbing"),
  38: ("滑板", "Skateboarding"),
  39: ("轮滑", "Roller Skating"),
  40: ("跑酷", "Parkour"),
  41: ("沙滩车", "ATV"),
  42: ("滑翔伞", "Paragliding"),
  43: ("铁人三项", "Triathlon"),
  44: ("越野跑", "Trail Running"),
  45: ("卡巴迪", "Kabaddi"),
  46: ("爬楼机", "Stair Climber"),
  47: ("爬楼梯", "Stair Climbing"),
  48: ("踏步机", "Stepper"),
  49: ("核心训练", "Core Training"),
  50: ("柔韧训练", "Flexibility Training"),
  51: ("普拉提", "Pilates"),
  52: ("体操", "Gymnastics"),
  53: ("拉伸", "Stretching"),
  54: ("力量训练", "Strength Training"),
  55: ("交叉训练", "Cross Training"),
  56: ("健身操", "Aerobics"),
  57: ("体能训练", "Physical Training"),
  58: ("墙球", "Wall Ball"),
  59: ("哑铃", "Dumbbells"),
  60: ("杠铃", "Barbell"),
  61: ("硬拉", "Deadlift"),
  62: ("上肢训练", "Upper Body Training"),
  63: ("仰卧起坐", "Sit-ups"),
  64: ("功能性训练", "Functional Training"),
  65: ("波比跳", "Burpee"),
  66: ("背部训练", "Back Training"),
  67: ("下肢训练", "Lower Body Training"),
  68: ("腰腹训练", "Abs Training"),
  69: ("高强度间歇训练", "High-Intensity Interval Training (HIIT)"),
  70: ("室内步行", "Indoor Walking"),
  71: ("室内跑步", "Indoor Running"),
  72: ("举重", "Weightlifting"),
  73: ("广场舞", "Square Dancing"),
  74: ("肚皮舞", "Belly Dance"),
  75: ("芭蕾舞", "Ballet"),
  76: ("尊巴", "Zumba"),
  77: ("拉丁舞", "Latin Dance"),
  78: ("街舞", "Street Dance"),
  79: ("民族舞", "Folk Dance"),
  80: ("爵士舞", "Jazz Dance"),
  81: ("拳击", "Boxing"),
  82: ("摔跤", "Wrestling"),
  83: ("武术", "Martial Arts"),
  84: ("太极", "Tai Chi"),
  85: ("泰拳", "Muay Thai"),
  86: ("柔道", "Judo"),
  87: ("跆拳道", "Taekwondo"),
  88: ("空手道", "Karate"),
  89: ("自由搏击", "Kickboxing"),
  90: ("击剑", "Fencing"),
  91: ("剑术", "Kendo"),
  92: ("排球", "Volleyball"),
  93: ("垒球", "Softball"),
  94: ("曲棍球", "Hockey"),
  95: ("乒乓球", "Table Tennis"),
  96: ("地板球", "Floorball"),
  97: ("手球", "Handball"),
  98: ("壁球", "Squash"),
  99: ("台球", "Billiards"),
  100: ("毽球", "Shuttlecock"),
  101: ("沙滩足球", "Beach Soccer"),
  102: ("沙滩排球", "Beach Volleyball"),
  103: ("藤球", "Sepak Takraw"),
  104: ("保龄球", "Bowling"),
  105: ("户外滑冰", "Outdoor Ice Skating"),
  106: ("冰壶", "Curling"),
  107: ("雪上运动", "Snow Sports"),
  108: ("雪地摩托", "Snowmobile"),
  109: ("冰球", "Ice Hockey"),
  110: ("雪车", "Bobsleigh"),
  111: ("雪橇", "Sledding"),
  112: ("滑雪", "Skiing"),
  113: ("射箭", "Archery"),
  114: ("飞镖", "Darts"),
  115: ("拔河", "Tug of War"),
  116: ("呼啦圈", "Hula Hoop"),
  117: ("放风筝", "Kite Flying"),
  118: ("马术运动", "Equestrian"),
  119: ("飞盘", "Frisbee"),
  120: ("钓鱼", "Fishing"),
  121: ("田径", "Athletics"),
  122: ("赛车", "Auto Racing"),
  123: ("户外跑步", "Outdoor Running"),
  124: ("户外步行", "Outdoor Walking"),
  125: ("健身球", "Gym Ball"),
  126: ("深蹲训练", "Squat Training"),
  127: ("舞蹈", "Dance"),
  128: ("竞技", "Competitive Sports"),
  129: ("球类", "Ball Sports"),
  130: ("健身游戏", "Fitness Game"),
  131: ("自由活动", "Free Activity"),
  132: ("自由体操", "Floor Exercise"),
  133: ("单杠", "Horizontal Bar"),
  134: ("双杠", "Parallel Bars"),
  135: ("蹦床", "Trampoline"),
  136: ("马拉松", "Marathon"),
  137: ("俯卧撑", "Push-ups"),
  138: ("棒垒球", "Baseball / Softball"),
  139: ("赛艇", "Rowing"),
  140: ("健走", "Brisk Walking"),
  141: ("跑步机", "Treadmill"),
  142: ("竞走", "Race Walking"),
  143: ("山地骑行", "Mountain Biking"),
  144: ("小轮车", "BMX"),
  145: ("定向越野", "Orienteering"),
  146: ("打猎", "Hunting"),
  147: ("越野摩托", "Motocross"),
  148: ("动感单车", "Spinning Bike"),
  149: ("室内健身", "Indoor Fitness"),
  150: ("混合有氧", "Mixed Aerobics"),
  151: ("团体操", "Group Gymnastics"),
  152: ("踏步训练", "Stepping Training"),
  153: ("战绳", "Battle Rope"),
  154: ("交际舞", "Ballroom Dancing"),
  155: ("嘻哈舞", "Hip-Hop Dance"),
  156: ("钢管舞", "Pole Dancing"),
  157: ("霹雳舞", "Breakdance"),
  158: ("现代舞", "Modern Dance"),
  159: ("迪斯科", "Disco"),
  160: ("踢踏舞", "Tap Dance"),
  161: ("柔术", "Jujitsu"),
  162: ("门球", "Croquet"),
  163: ("马球", "Polo"),
  164: ("躲避球", "Dodgeball"),
  165: ("室内足球", "Indoor Soccer"),
  166: ("沙包球", "Beanbag Toss"),
  167: ("地掷球", "Bocce Ball"),
  168: ("回力球", "Jai Alai"),
  169: ("龙舟", "Dragon Boat"),
  170: ("漂流", "Rafting"),
  171: ("滑水", "Water Skiing"),
  172: ("双板滑雪", "Downhill Skiing (Two Skis)"),
  173: ("单板滑雪", "Snowboarding"),
  174: ("高山滑雪", "Alpine Skiing"),
  175: ("越野滑雪", "Cross-Country Skiing"),
  176: ("定向滑雪", "Ski Orienteering"),
  177: ("冬季两项", "Biathlon"),
  178: ("室内滑冰", "Indoor Ice Skating"),
  179: ("雪鞋健行", "Snowshoeing"),
  180: ("踢毽子", "Jianzi (Shuttlecock Kicking)"),
  181: ("电子竞技", "Esports"),
  182: ("漫步机", "Air Walker"),
  183: ("秋千", "Swing"),
  184: ("沙狐球", "Shuffleboard"),
  185: ("桌上足球", "Table Soccer / Foosball"),
  186: ("体感游戏", "Motion-Sensing Game"),
  187: ("国际象棋", "Chess"),
  188: ("国际跳棋", "Checkers / Draughts"),
  189: ("围棋", "Go"),
  190: ("桥牌", "Bridge"),
  191: ("桌游", "Board Game"),
  192: ("爬楼", "Climbing Stairs"),
  193: ("驾车", "Driving"),
  194: ("坐姿推举", "Seated Press"),
  195: ("坐姿胸部推举", "Seated Chest Press"),
  196: ("全速跑", "Sprint Running"),
  197: ("变速跑", "Interval / Variable-Speed Running"),
  198: ("赛场骑行", "Track Cycling"),
  199: ("军棋", "Luzhanqi (Military Chess)"),
  200: ("麻将", "Mahjong"),
  201: ("扑克", "Poker"),
  202: ("五子棋", "Gomoku / Five in a Row"),
  203: ("中国象棋", "Chinese Chess (Xiangqi)"),
  204: ("跳高", "High Jump"),
  205: ("跳远", "Long Jump"),
  206: ("打陀螺", "Spinning Top"),
  207: ("冲浪", "Surfing"),
  208: ("壶铃训练", "Kettlebell Training"),
  209: ("室内冲浪", "Indoor Surfing"),
  210: ("对战游戏", "Versus Game"),
  211: ("帆船运动", "Sailing"),
  212: ("平板支撑", "Plank"),
  213: ("户外徒步", "Outdoor Trekking"),
  214: ("泳池游泳", "Pool Swimming"),
  215: ("滑板车", "Scooter"),
  216: ("综合格斗", "Mixed Martial Arts (MMA)"),
  217: ("袋棍球", "Lacrosse"),
  218: ("跳伞", "Parachuting"),
  219: ("蹦极", "Bungee Jumping"),
  220: ("障碍赛", "Obstacle Race"),
  221: ("呼吸训练", "Breathing Training"),
};

enum SportCategory {
  all('全部', 'All', '🏅'),
  runWalk('跑走', 'Run & Walk', '🏃'),
  cycling('骑行', 'Cycling', '🚴'),
  ball('球类', 'Ball', '🏀'),
  fitness('健身', 'Fitness', '🏋️'),
  water('水上', 'Water', '🏊'),
  outdoor('户外', 'Outdoor', '🏔️'),
  other('其他', 'Other', '⚡');

  const SportCategory(this.zh, this.en, this.icon);

  final String zh;
  final String en;
  final String icon;

  String label() => DisplayLabels.t(zh, en);
}

(SportCategory, String) sportCategoryAndIcon(int? code) {
  final zh = code != null ? (kSportNames[code]?.$1 ?? '') : '';
  if (zh.contains('泳') ||
      zh.contains('水') ||
      zh.contains('冲浪') ||
      zh.contains('划船') ||
      zh.contains('皮划艇') ||
      zh.contains('桨板') ||
      zh.contains('帆船') ||
      zh.contains('摩托艇') ||
      zh.contains('潜水')) {
    return (SportCategory.water, '🏊');
  }
  if (zh.contains('骑行') || zh.contains('单车')) {
    return (SportCategory.cycling, '🚴');
  }
  if (zh.contains('跑') || zh.contains('步') || zh.contains('走') || zh.contains('竞走')) {
    return (SportCategory.runWalk, (zh.contains('走') || zh.contains('散步')) ? '🚶' : '🏃');
  }
  if (zh.contains('羽毛球')) return (SportCategory.ball, '🏸');
  if (zh.contains('篮球')) return (SportCategory.ball, '🏀');
  if (zh.contains('足球')) return (SportCategory.ball, '⚽');
  if (zh.contains('乒乓')) return (SportCategory.ball, '🏓');
  if (zh.contains('网球')) return (SportCategory.ball, '🎾');
  if (zh.contains('高尔夫')) return (SportCategory.ball, '⛳');
  if (zh.contains('球')) return (SportCategory.ball, '🏐');
  if (zh.contains('登山') ||
      zh.contains('徒步') ||
      zh.contains('攀岩') ||
      zh.contains('越野') ||
      zh.contains('滑雪') ||
      zh.contains('滑板') ||
      zh.contains('轮滑') ||
      zh.contains('跳伞') ||
      zh.contains('蹦极') ||
      zh.contains('铁人')) {
    return (SportCategory.outdoor, '🏔️');
  }
  if (zh.contains('瑜伽') || zh.contains('普拉提')) return (SportCategory.fitness, '🧘');
  if (zh.contains('跳绳')) return (SportCategory.fitness, '🪢');
  if (zh.contains('拳击') || zh.contains('格斗') || zh.contains('跆拳道') || zh.contains('空手道')) {
    return (SportCategory.fitness, '🥊');
  }
  if (zh.contains('舞')) return (SportCategory.fitness, '💃');
  if (zh.contains('训练') ||
      zh.contains('健身') ||
      zh.contains('哑铃') ||
      zh.contains('杠铃') ||
      zh.contains('硬拉') ||
      zh.contains('推举') ||
      zh.contains('划船机') ||
      zh.contains('椭圆机') ||
      zh.contains('踏步') ||
      zh.contains('爬楼') ||
      zh.contains('平板') ||
      zh.contains('拉伸') ||
      zh.contains('操') ||
      zh.contains('呼吸')) {
    return (SportCategory.fitness, '🏋️');
  }
  return (SportCategory.other, '⚡');
}
