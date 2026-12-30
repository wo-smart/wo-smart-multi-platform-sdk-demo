// AUTO-GENERATED FROM spec/api/ BY tools/codegen/generate_flutter.py — DO NOT EDIT MANUALLY.
// ignore_for_file: constant_identifier_names, non_constant_identifier_names


/// 设备协议类型标识（WS SDK 统一支持 CM、CV、JW、CS 四种设备协议类型；手表、戒指等具体设备形态由 SDK 自动识别与适配）
enum WSVendor {
  jw('jw'),
  cv('cv'),
  cm('cm'),
  cs('cs');

  const WSVendor(this.wireValue);
  final String wireValue;

  static WSVendor? fromWireValue(String value) {
    for (final v in values) {
      if (v.wireValue == value) return v;
    }
    return null;
  }
}

/// 宿主系统蓝牙适配器与权限状态
enum WSBleAdapterState {
  unknown('unknown'),
  poweredOff('poweredOff'),
  unauthorized('unauthorized'),
  poweredOn('poweredOn');

  const WSBleAdapterState(this.wireValue);
  final String wireValue;

  static WSBleAdapterState? fromWireValue(String value) {
    for (final v in values) {
      if (v.wireValue == value) return v;
    }
    return null;
  }
}

/// 设备物理形态类型（扫描广播可识别时直接给出，否则连接后由 readDeviceInfo 补齐）
enum WSDeviceType {
  watch('watch'),
  band('band'),
  screenlessBand('screenlessBand'),
  ring('ring'),
  glasses('glasses'),
  unknown('unknown');

  const WSDeviceType(this.wireValue);
  final String wireValue;

  static WSDeviceType? fromWireValue(String value) {
    for (final v in values) {
      if (v.wireValue == value) return v;
    }
    return null;
  }
}

/// 会话连接托管模式
enum WSConnectMode {
  once('once'),
  autoReconnect('autoReconnect');

  const WSConnectMode(this.wireValue);
  final String wireValue;

  static WSConnectMode? fromWireValue(String value) {
    for (final v in values) {
      if (v.wireValue == value) return v;
    }
    return null;
  }
}

/// 单设备会话生命周期阶段状态机
enum WSSessionPhase {
  idle('idle'),
  connecting('connecting'),
  connected('connected'),
  authenticating('authenticating'),
  ready('ready'),
  authRejected('authRejected'),
  reconnecting('reconnecting'),
  disconnected('disconnected'),
  failed('failed'),
  disposed('disposed');

  const WSSessionPhase(this.wireValue);
  final String wireValue;

  static WSSessionPhase? fromWireValue(String value) {
    for (final v in values) {
      if (v.wireValue == value) return v;
    }
    return null;
  }
}

/// 鉴权未就绪（phase == authRejected）时需要上层引导用户执行的后续交互动作
enum WSAuthAction {
  none('none'),
  confirmForceBind('confirmForceBind'),
  inputPassword('inputPassword'),
  confirmOnDevice('confirmOnDevice');

  const WSAuthAction(this.wireValue);
  final String wireValue;

  static WSAuthAction? fromWireValue(String value) {
    for (final v in values) {
      if (v.wireValue == value) return v;
    }
    return null;
  }
}

/// 写/控操作完成时的真实确认等级，严禁将单向盲发伪装为已验证
enum WSConfirmationLevel {
  written('written'),
  acked('acked'),
  replied('replied'),
  verified('verified');

  const WSConfirmationLevel(this.wireValue);
  final String wireValue;

  static WSConfirmationLevel? fromWireValue(String value) {
    for (final v in values) {
      if (v.wireValue == value) return v;
    }
    return null;
  }
}

/// 统一的生理与环境健康指标类型枚举
enum WSMetricType {
  heartRate('heartRate'),
  spO2('spO2'),
  bloodPressure('bloodPressure'),
  bloodGlucose('bloodGlucose'),
  temperature('temperature'),
  pressure('pressure'),
  hrv('hrv'),
  ecg('ecg'),
  uricAcid('uricAcid'),
  bloodLipid('bloodLipid'),
  heatStress('heatStress'),
  bodyEnergy('bodyEnergy'),
  respiratoryRate('respiratoryRate'),
  sleepApnea('sleepApnea');

  const WSMetricType(this.wireValue);
  final String wireValue;

  static WSMetricType? fromWireValue(String value) {
    for (final v in values) {
      if (v.wireValue == value) return v;
    }
    return null;
  }
}

/// 健康记录产生来源模式
enum WSMeasureMode {
  auto('auto'),
  spot('spot'),
  continuous('continuous');

  const WSMeasureMode(this.wireValue);
  final String wireValue;

  static WSMeasureMode? fromWireValue(String value) {
    for (final v in values) {
      if (v.wireValue == value) return v;
    }
    return null;
  }
}

/// 手动点测中断或失败原因
enum WSMeasureFailureReason {
  notWearing('notWearing'),
  motionArtifact('motionArtifact'),
  deviceBusy('deviceBusy'),
  timeout('timeout'),
  aborted('aborted'),
  protocolError('protocolError');

  const WSMeasureFailureReason(this.wireValue);
  final String wireValue;

  static WSMeasureFailureReason? fromWireValue(String value) {
    for (final v in values) {
      if (v.wireValue == value) return v;
    }
    return null;
  }
}

/// 电池充电状态
enum WSChargingState {
  notCharging('notCharging'),
  charging('charging'),
  full('full'),
  unknown('unknown');

  const WSChargingState(this.wireValue);
  final String wireValue;

  static WSChargingState? fromWireValue(String value) {
    for (final v in values) {
      if (v.wireValue == value) return v;
    }
    return null;
  }
}

/// 生理性别（用于步长与基础代谢卡路里计算）
enum WSGender {
  male('male'),
  female('female'),
  other('other');

  const WSGender(this.wireValue);
  final String wireValue;

  static WSGender? fromWireValue(String value) {
    for (final v in values) {
      if (v.wireValue == value) return v;
    }
    return null;
  }
}

/// 佩戴手习惯
enum WSWearingWrist {
  left('left'),
  right('right');

  const WSWearingWrist(this.wireValue);
  final String wireValue;

  static WSWearingWrist? fromWireValue(String value) {
    for (final v in values) {
      if (v.wireValue == value) return v;
    }
    return null;
  }
}

/// 设备端日期展示顺序
enum WSDateFormat {
  ymd('ymd'),
  mdy('mdy'),
  dmy('dmy');

  const WSDateFormat(this.wireValue);
  final String wireValue;

  static WSDateFormat? fromWireValue(String value) {
    for (final v in values) {
      if (v.wireValue == value) return v;
    }
    return null;
  }
}

/// 温度显示单位
enum WSTemperatureUnit {
  celsius('celsius'),
  fahrenheit('fahrenheit');

  const WSTemperatureUnit(this.wireValue);
  final String wireValue;

  static WSTemperatureUnit? fromWireValue(String value) {
    for (final v in values) {
      if (v.wireValue == value) return v;
    }
    return null;
  }
}

/// 血糖显示单位
enum WSBloodGlucoseUnit {
  mmolL('mmolL'),
  mgdL('mgdL');

  const WSBloodGlucoseUnit(this.wireValue);
  final String wireValue;

  static WSBloodGlucoseUnit? fromWireValue(String value) {
    for (final v in values) {
      if (v.wireValue == value) return v;
    }
    return null;
  }
}

/// 血压显示单位
enum WSBloodPressureUnit {
  mmHg('mmHg'),
  kPa('kPa');

  const WSBloodPressureUnit(this.wireValue);
  final String wireValue;

  static WSBloodPressureUnit? fromWireValue(String value) {
    for (final v in values) {
      if (v.wireValue == value) return v;
    }
    return null;
  }
}

/// 尿酸显示单位
enum WSUricAcidUnit {
  umolL('umolL'),
  mgdL('mgdL');

  const WSUricAcidUnit(this.wireValue);
  final String wireValue;

  static WSUricAcidUnit? fromWireValue(String value) {
    for (final v in values) {
      if (v.wireValue == value) return v;
    }
    return null;
  }
}

/// 血脂显示单位
enum WSBloodLipidUnit {
  mmolL('mmolL'),
  mgdL('mgdL');

  const WSBloodLipidUnit(this.wireValue);
  final String wireValue;

  static WSBloodLipidUnit? fromWireValue(String value) {
    for (final v in values) {
      if (v.wireValue == value) return v;
    }
    return null;
  }
}

/// 统一设备界面语言枚举（对齐小程序 LanguageType.js 共 35 种语言，双向映射见 mappings-language.json）
enum WSLanguage {
  zhHans('zhHans'),
  zhHant('zhHant'),
  en('en'),
  ja('ja'),
  ko('ko'),
  de('de'),
  ru('ru'),
  es('es'),
  it('it'),
  fr('fr'),
  vi('vi'),
  pt('pt'),
  th('th'),
  pl('pl'),
  sv('sv'),
  tr('tr'),
  nl('nl'),
  cs('cs'),
  ar('ar'),
  hu('hu'),
  el('el'),
  ro('ro'),
  sk('sk'),
  id('id'),
  ptBr('ptBr'),
  hr('hr'),
  lt('lt'),
  uk('uk'),
  hi('hi'),
  he('he'),
  da('da'),
  fa('fa'),
  fi('fi'),
  ms('ms'),
  koKp('koKp');

  const WSLanguage(this.wireValue);
  final String wireValue;

  static WSLanguage? fromWireValue(String value) {
    for (final v in values) {
      if (v.wireValue == value) return v;
    }
    return null;
  }
}

/// 周期性健康行为提醒类型
enum WSReminderType {
  sedentary('sedentary'),
  drinkWater('drinkWater'),
  handWash('handWash'),
  medication('medication');

  const WSReminderType(this.wireValue);
  final String wireValue;

  static WSReminderType? fromWireValue(String value) {
    for (final v in values) {
      if (v.wireValue == value) return v;
    }
    return null;
  }
}

/// 消息通知应用通道标准枚举（内部自动映射各协议开关位图）
enum WSAppChannel {
  phoneCall('phoneCall'),
  sms('sms'),
  wechat('wechat'),
  qq('qq'),
  whatsapp('whatsapp'),
  facebook('facebook'),
  messenger('messenger'),
  instagram('instagram'),
  twitter('twitter'),
  telegram('telegram'),
  line('line'),
  skype('skype'),
  kakaoTalk('kakaoTalk'),
  snapchat('snapchat'),
  linkedin('linkedin'),
  tiktok('tiktok'),
  youtube('youtube'),
  gmail('gmail'),
  outlook('outlook'),
  calendar('calendar'),
  dingTalk('dingTalk'),
  feishu('feishu'),
  wecom('wecom'),
  other('other');

  const WSAppChannel(this.wireValue);
  final String wireValue;

  static WSAppChannel? fromWireValue(String value) {
    for (final v in values) {
      if (v.wireValue == value) return v;
    }
    return null;
  }
}

/// 手机通话状态同步枚举
enum WSCallState {
  incoming('incoming'),
  answered('answered'),
  rejected('rejected'),
  ended('ended'),
  missed('missed');

  const WSCallState(this.wireValue);
  final String wireValue;

  static WSCallState? fromWireValue(String value) {
    for (final v in values) {
      if (v.wireValue == value) return v;
    }
    return null;
  }
}

/// 手环侧触发的来电操作动作
enum WSCallAction {
  answer('answer'),
  reject('reject'),
  mute('mute');

  const WSCallAction(this.wireValue);
  final String wireValue;

  static WSCallAction? fromWireValue(String value) {
    for (final v in values) {
      if (v.wireValue == value) return v;
    }
    return null;
  }
}

/// 手机音乐播放状态
enum WSMusicPlayState {
  paused('paused'),
  playing('playing'),
  stopped('stopped');

  const WSMusicPlayState(this.wireValue);
  final String wireValue;

  static WSMusicPlayState? fromWireValue(String value) {
    for (final v in values) {
      if (v.wireValue == value) return v;
    }
    return null;
  }
}

/// 手环侧触发的音乐控制动作
enum WSMusicAction {
  play('play'),
  pause('pause'),
  togglePlayPause('togglePlayPause'),
  previous('previous'),
  next('next'),
  volumeUp('volumeUp'),
  volumeDown('volumeDown');

  const WSMusicAction(this.wireValue);
  final String wireValue;

  static WSMusicAction? fromWireValue(String value) {
    for (final v in values) {
      if (v.wireValue == value) return v;
    }
    return null;
  }
}

/// 统一气象状况编码
enum WSWeatherCode {
  clear('clear'),
  partlyCloudy('partlyCloudy'),
  cloudy('cloudy'),
  overcast('overcast'),
  lightRain('lightRain'),
  moderateRain('moderateRain'),
  heavyRain('heavyRain'),
  thunderstorm('thunderstorm'),
  sleet('sleet'),
  lightSnow('lightSnow'),
  heavySnow('heavySnow'),
  fog('fog'),
  haze('haze'),
  sandstorm('sandstorm'),
  windy('windy'),
  unknown('unknown');

  const WSWeatherCode(this.wireValue);
  final String wireValue;

  static WSWeatherCode? fromWireValue(String value) {
    for (final v in values) {
      if (v.wireValue == value) return v;
    }
    return null;
  }
}

/// 统一运动锻炼类型枚举（严格对齐 Android CSSportInfo 与小程序 WSSportType 的 1..221 整型编码，三家双向转换见 mappings-sport.json）
enum WSSportType {
  unknown('unknown', 0),
  gpsWalking('gpsWalking', 1),
  gpsRunning('gpsRunning', 2),
  gpsCycling('gpsCycling', 3),
  gpsTrailRunning('gpsTrailRunning', 4),
  gpsOnFoot('gpsOnFoot', 5),
  walking('walking', 6),
  running('running', 7),
  cycling('cycling', 8),
  skipping('skipping', 9),
  badminton('badminton', 10),
  basketball('basketball', 11),
  football('football', 12),
  swimming('swimming', 13),
  climbing('climbing', 14),
  tennis('tennis', 15),
  rugby('rugby', 16),
  golf('golf', 17),
  yoga('yoga', 18),
  fitness('fitness', 19),
  baseball('baseball', 20),
  elliptical('elliptical', 21),
  indoorCycling('indoorCycling', 22),
  freeTraining('freeTraining', 23),
  rowingMachine('rowingMachine', 24),
  waterPolo('waterPolo', 25),
  otherWaterSports('otherWaterSports', 26),
  paddleBoarding('paddleBoarding', 27),
  waterSkiing('waterSkiing', 28),
  kayaking('kayaking', 29),
  powerboating('powerboating', 30),
  finswimming('finswimming', 31),
  diving('diving', 32),
  artisticSwimming('artisticSwimming', 33),
  snorkeling('snorkeling', 34),
  kitesurfing('kitesurfing', 35),
  openWaterSwim('openWaterSwim', 36),
  rockClimbing('rockClimbing', 37),
  skateboarding('skateboarding', 38),
  rollerSkating('rollerSkating', 39),
  parkour('parkour', 40),
  atv('atv', 41),
  paragliding('paragliding', 42),
  triathlon('triathlon', 43),
  trailRunning('trailRunning', 44),
  kabaddi('kabaddi', 45),
  stairClimber('stairClimber', 46),
  stairClimbing('stairClimbing', 47),
  stepper('stepper', 48),
  coreTraining('coreTraining', 49),
  flexibility('flexibility', 50),
  pilates('pilates', 51),
  gymnastics('gymnastics', 52),
  stretching('stretching', 53),
  strength('strength', 54),
  crossTraining('crossTraining', 55),
  aerobics('aerobics', 56),
  physicalTraining('physicalTraining', 57),
  wallBall('wallBall', 58),
  dumbbells('dumbbells', 59),
  barbell('barbell', 60),
  deadlift('deadlift', 61),
  upperBody('upperBody', 62),
  sitUps('sitUps', 63),
  functionalTraining('functionalTraining', 64),
  burpee('burpee', 65),
  back('back', 66),
  lowerBody('lowerBody', 67),
  abs('abs', 68),
  hiit('hiit', 69),
  indoorWalking('indoorWalking', 70),
  indoorRunning('indoorRunning', 71),
  weightlifting('weightlifting', 72),
  squareDancing('squareDancing', 73),
  bellyDance('bellyDance', 74),
  ballet('ballet', 75),
  zumba('zumba', 76),
  latinDance('latinDance', 77),
  streetDance('streetDance', 78),
  folkDance('folkDance', 79),
  jazzDance('jazzDance', 80),
  boxing('boxing', 81),
  wrestling('wrestling', 82),
  martialArts('martialArts', 83),
  taiChi('taiChi', 84),
  muayThai('muayThai', 85),
  judo('judo', 86),
  taekwondo('taekwondo', 87),
  karate('karate', 88),
  kickboxing('kickboxing', 89),
  fencing('fencing', 90),
  kendo('kendo', 91),
  volleyball('volleyball', 92),
  softball('softball', 93),
  hockey('hockey', 94),
  tableTennis('tableTennis', 95),
  cricket('cricket', 96),
  handball('handball', 97),
  squash('squash', 98),
  billiards('billiards', 99),
  shuttlecock('shuttlecock', 100),
  beachSoccer('beachSoccer', 101),
  beachVolleyball('beachVolleyball', 102),
  sepakTakraw('sepakTakraw', 103),
  bowling('bowling', 104),
  iceSkating('iceSkating', 105),
  curling('curling', 106),
  otherWinterSports('otherWinterSports', 107),
  snowmobile('snowmobile', 108),
  iceHockey('iceHockey', 109),
  bobsleigh('bobsleigh', 110),
  sledding('sledding', 111),
  skiing('skiing', 112),
  archery('archery', 113),
  darts('darts', 114),
  tugOfWar('tugOfWar', 115),
  hulaHoop('hulaHoop', 116),
  kiteFlying('kiteFlying', 117),
  houseRiding('houseRiding', 118),
  frisbee('frisbee', 119),
  fishing('fishing', 120),
  athletics('athletics', 121),
  autoRacing('autoRacing', 122),
  outdoorRunning('outdoorRunning', 123),
  outdoorWalk('outdoorWalk', 124),
  gymBall('gymBall', 125),
  squatTraining('squatTraining', 126),
  dance('dance', 127),
  sports('sports', 128),
  balls('balls', 129),
  fitnessGame('fitnessGame', 130),
  freeTime('freeTime', 131),
  floorExercise('floorExercise', 132),
  horizontalbar('horizontalbar', 133),
  parallelbars('parallelbars', 134),
  trampoline('trampoline', 135),
  marathon('marathon', 136),
  pushUps('pushUps', 137),
  baseballSoftball('baseballSoftball', 138),
  rowing('rowing', 139),
  strongwalk('strongwalk', 140),
  treadmill('treadmill', 141),
  racewalking('racewalking', 142),
  mountainbiking('mountainbiking', 143),
  bmx('bmx', 144),
  orienteering('orienteering', 145),
  hunt('hunt', 146),
  motocross('motocross', 147),
  spinningbike('spinningbike', 148),
  indoorfitness('indoorfitness', 149),
  mixedaerobic('mixedaerobic', 150),
  groupgymnastics('groupgymnastics', 151),
  steppingtraining('steppingtraining', 152),
  battlerope('battlerope', 153),
  ballroomdancing('ballroomdancing', 154),
  hiphopdance('hiphopdance', 155),
  poledancing('poledancing', 156),
  breakdance('breakdance', 157),
  moderndance('moderndance', 158),
  disco('disco', 159),
  tapdance('tapdance', 160),
  jujitsu('jujitsu', 161),
  croquet('croquet', 162),
  polo('polo', 163),
  dodgeball('dodgeball', 164),
  indoorsoccer('indoorsoccer', 165),
  sandbagball('sandbagball', 166),
  bocceball('bocceball', 167),
  jaileyball('jaileyball', 168),
  dragonboat('dragonboat', 169),
  drifting('drifting', 170),
  waterskiing('waterskiing', 171),
  snowboarding('snowboarding', 172),
  snowboard('snowboard', 173),
  alpineskiing('alpineskiing', 174),
  crosscountryskiing('crosscountryskiing', 175),
  orienteeringski('orienteeringski', 176),
  bathlon('bathlon', 177),
  indoorskating('indoorskating', 178),
  snowshoeing('snowshoeing', 179),
  shuttlecockkicking('shuttlecockkicking', 180),
  esports('esports', 181),
  wanderingmachine('wanderingmachine', 182),
  swing('swing', 183),
  shuffleboard('shuffleboard', 184),
  tablesoccer('tablesoccer', 185),
  somatosensorygame('somatosensorygame', 186),
  internationalchess('internationalchess', 187),
  draughts('draughts', 188),
  go('go', 189),
  bridge('bridge', 190),
  boardgame('boardgame', 191),
  climbingthestairs('climbingthestairs', 192),
  drive('drive', 193),
  seatedpush('seatedpush', 194),
  seatedchestpress('seatedchestpress', 195),
  fullspeedrun('fullspeedrun', 196),
  variablespeedrun('variablespeedrun', 197),
  raceriding('raceriding', 198),
  militarychess('militarychess', 199),
  mahjong('mahjong', 200),
  poker('poker', 201),
  gobang('gobang', 202),
  chinesechess('chinesechess', 203),
  highjump('highjump', 204),
  longjump('longjump', 205),
  spinningtop('spinningtop', 206),
  surfing('surfing', 207),
  kettlebellTraining('kettlebellTraining', 208),
  indoorSurfing('indoorSurfing', 209),
  versusGame('versusGame', 210),
  sailingSports('sailingSports', 211),
  plankSupport('plankSupport', 212),
  outdoorTrekking('outdoorTrekking', 213),
  poolSwimming('poolSwimming', 214),
  scooter('scooter', 215),
  mma('mma', 216),
  lacrosse('lacrosse', 217),
  parachuting('parachuting', 218),
  bungeeJumping('bungeeJumping', 219),
  obstacleRace('obstacleRace', 220),
  breathTraining('breathTraining', 221);

  const WSSportType(this.wireValue, this.code);
  final String wireValue;
  final int? code;

  static WSSportType? fromWireValue(String value) {
    for (final v in values) {
      if (v.wireValue == value) return v;
    }
    return null;
  }

  static WSSportType? fromCode(int code) {
    for (final v in values) {
      if (v.code == code) return v;
    }
    return null;
  }
}

/// 设备端运动会话运行状态
enum WSSportRunState {
  idle('idle'),
  running('running'),
  paused('paused'),
  ended('ended');

  const WSSportRunState(this.wireValue);
  final String wireValue;

  static WSSportRunState? fromWireValue(String value) {
    for (final v in values) {
      if (v.wireValue == value) return v;
    }
    return null;
  }
}

/// JW 协议离散睡眠状态跳变点原始模式码（仅小程序端同步 JW 设备时对外产出，Android/iOS/Flutter 在内部落表合并为 WSSleepSession）
enum WSSleepPointMode {
  light('light', 1),
  deep('deep', 2),
  awake('awake', 3),
  rem('rem', 4);

  const WSSleepPointMode(this.wireValue, this.code);
  final String wireValue;
  final int? code;

  static WSSleepPointMode? fromWireValue(String value) {
    for (final v in values) {
      if (v.wireValue == value) return v;
    }
    return null;
  }

  static WSSleepPointMode? fromCode(int code) {
    for (final v in values) {
      if (v.code == code) return v;
    }
    return null;
  }
}

/// 标准睡眠分期类型
enum WSSleepStageType {
  awake('awake'),
  light('light'),
  deep('deep'),
  rem('rem');

  const WSSleepStageType(this.wireValue);
  final String wireValue;

  static WSSleepStageType? fromWireValue(String value) {
    for (final v in values) {
      if (v.wireValue == value) return v;
    }
    return null;
  }
}

/// 血糖测量餐前/餐后状态标记
enum WSMealState {
  unspecified('unspecified'),
  fasting('fasting'),
  beforeMeal('beforeMeal'),
  afterMeal('afterMeal');

  const WSMealState(this.wireValue);
  final String wireValue;

  static WSMealState? fromWireValue(String value) {
    for (final v in values) {
      if (v.wireValue == value) return v;
    }
    return null;
  }
}

/// 多设备群发时跳过某台设备的原因
enum WSBroadcastSkipReason {
  notReady('notReady'),
  unsupported('unsupported');

  const WSBroadcastSkipReason(this.wireValue);
  final String wireValue;

  static WSBroadcastSkipReason? fromWireValue(String value) {
    for (final v in values) {
      if (v.wireValue == value) return v;
    }
    return null;
  }
}

/// 历史记录查询时间排序方向
enum WSSortOrder {
  asc('asc'),
  desc('desc');

  const WSSortOrder(this.wireValue);
  final String wireValue;

  static WSSortOrder? fromWireValue(String value) {
    for (final v in values) {
      if (v.wireValue == value) return v;
    }
    return null;
  }
}

/// SDK 日志与帧级 Trace 输出级别
enum WSLogLevel {
  none('none'),
  error('error'),
  warn('warn'),
  info('info'),
  frameTrace('frameTrace');

  const WSLogLevel(this.wireValue);
  final String wireValue;

  static WSLogLevel? fromWireValue(String value) {
    for (final v in values) {
      if (v.wireValue == value) return v;
    }
    return null;
  }
}

/// 设备主控芯片平台类型（广播或固件查询获得，供后续 OTA 升级路由）
enum WSMcuPlatform {
  unknown('unknown'),
  realtek('realtek'),
  nordic('nordic'),
  goodix('goodix'),
  jieli('jieli'),
  bluetrum('bluetrum'),
  huntersun('huntersun'),
  sifli('sifli');

  const WSMcuPlatform(this.wireValue);
  final String wireValue;

  static WSMcuPlatform? fromWireValue(String value) {
    for (final v in values) {
      if (v.wireValue == value) return v;
    }
    return null;
  }
}

/// 设备震动马达强度档位
enum WSVibrationLevel {
  off('off'),
  weak('weak'),
  medium('medium'),
  strong('strong');

  const WSVibrationLevel(this.wireValue);
  final String wireValue;

  static WSVibrationLevel? fromWireValue(String value) {
    for (final v in values) {
      if (v.wireValue == value) return v;
    }
    return null;
  }
}

/// 无屏戒指/手环/眼镜的 LED 指示灯效模式
enum WSLightEffect {
  off('off'),
  solid('solid'),
  breathing('breathing'),
  flashing('flashing'),
  red('red'),
  green('green'),
  blue('blue');

  const WSLightEffect(this.wireValue);
  final String wireValue;

  static WSLightEffect? fromWireValue(String value) {
    for (final v in values) {
      if (v.wireValue == value) return v;
    }
    return null;
  }
}

/// 戒指/眼镜手势触发物理方式
enum WSTouchControlMode {
  touch('touch'),
  tap('tap');

  const WSTouchControlMode(this.wireValue);
  final String wireValue;

  static WSTouchControlMode? fromWireValue(String value) {
    for (final v in values) {
      if (v.wireValue == value) return v;
    }
    return null;
  }
}

/// 戒指/眼镜触控远程控制手机的目标应用场景
enum WSRemoteControlTarget {
  none('none'),
  camera('camera'),
  shortVideo('shortVideo'),
  mediaPlayer('mediaPlayer'),
  ebook('ebook'),
  slides('slides');

  const WSRemoteControlTarget(this.wireValue);
  final String wireValue;

  static WSRemoteControlTarget? fromWireValue(String value) {
    for (final v in values) {
      if (v.wireValue == value) return v;
    }
    return null;
  }
}

/// 阅读器远控翻页方向模式
enum WSEbookPageDirection {
  upDown('upDown'),
  leftRight('leftRight'),
  other('other');

  const WSEbookPageDirection(this.wireValue);
  final String wireValue;

  static WSEbookPageDirection? fromWireValue(String value) {
    for (final v in values) {
      if (v.wireValue == value) return v;
    }
    return null;
  }
}

/// 设备出厂激活状态
enum WSActivationState {
  notActivated('notActivated'),
  activating('activating'),
  activated('activated');

  const WSActivationState(this.wireValue);
  final String wireValue;

  static WSActivationState? fromWireValue(String value) {
    for (final v in values) {
      if (v.wireValue == value) return v;
    }
    return null;
  }
}

/// 端侧麦克风录音运行状态
enum WSRecordingState {
  idle('idle'),
  recording('recording'),
  paused('paused');

  const WSRecordingState(this.wireValue);
  final String wireValue;

  static WSRecordingState? fromWireValue(String value) {
    for (final v in values) {
      if (v.wireValue == value) return v;
    }
    return null;
  }
}

/// 端侧录音存储或流传输音频编码格式
enum WSAudioFormat {
  opus('opus'),
  mp3('mp3'),
  wav('wav'),
  pcm('pcm');

  const WSAudioFormat(this.wireValue);
  final String wireValue;

  static WSAudioFormat? fromWireValue(String value) {
    for (final v in values) {
      if (v.wireValue == value) return v;
    }
    return null;
  }
}
