// AUTO-GENERATED FROM spec/api/ BY tools/codegen/generate_mp.py — DO NOT EDIT MANUALLY.

import type { WSTransport } from '../../transport/generated/ws_transport.js';

export type UnsubscribeFn = () => void;

export type {
  WSTransport,
  WSTransportConnection,
  WSTransportCapabilities,
  WSTransportChannelDescriptor,
  WSTransportEndpoint,
  WSTransportConnectRequest,
  WSTransportWriteOptions,
  WSTransportPacket,
  WSTransportDisconnectEvent,
  WSTransportMedium,
  WSTransportState,
} from '../../transport/generated/ws_transport.js';
export { WSTransportMedium, WSTransportState } from '../../transport/generated/ws_transport.js';

/** 设备协议类型标识（WS SDK 统一支持 CM、CV、JW、CS 四种设备协议类型；手表、戒指等具体设备形态由 SDK 自动识别与适配） */
export declare const WSVendor: Readonly<{
  readonly jw: "jw";
  readonly cv: "cv";
  readonly cm: "cm";
  readonly cs: "cs";
}>;
export type WSVendor = "jw" | "cv" | "cm" | "cs";

/** 宿主系统蓝牙适配器与权限状态 */
export declare const WSBleAdapterState: Readonly<{
  readonly unknown: "unknown";
  readonly poweredOff: "poweredOff";
  readonly unauthorized: "unauthorized";
  readonly poweredOn: "poweredOn";
}>;
export type WSBleAdapterState = "unknown" | "poweredOff" | "unauthorized" | "poweredOn";

/** 设备物理形态类型（扫描广播可识别时直接给出，否则连接后由 readDeviceInfo 补齐） */
export declare const WSDeviceType: Readonly<{
  readonly watch: "watch";
  readonly band: "band";
  readonly screenlessBand: "screenlessBand";
  readonly ring: "ring";
  readonly glasses: "glasses";
  readonly unknown: "unknown";
}>;
export type WSDeviceType = "watch" | "band" | "screenlessBand" | "ring" | "glasses" | "unknown";

/** 会话连接托管模式 */
export declare const WSConnectMode: Readonly<{
  readonly once: "once";
  readonly autoReconnect: "autoReconnect";
}>;
export type WSConnectMode = "once" | "autoReconnect";

/** 单设备会话生命周期阶段状态机 */
export declare const WSSessionPhase: Readonly<{
  readonly idle: "idle";
  readonly connecting: "connecting";
  readonly connected: "connected";
  readonly authenticating: "authenticating";
  readonly ready: "ready";
  readonly authRejected: "authRejected";
  readonly reconnecting: "reconnecting";
  readonly disconnected: "disconnected";
  readonly failed: "failed";
  readonly disposed: "disposed";
}>;
export type WSSessionPhase = "idle" | "connecting" | "connected" | "authenticating" | "ready" | "authRejected" | "reconnecting" | "disconnected" | "failed" | "disposed";

/** 鉴权未就绪（phase == authRejected）时需要上层引导用户执行的后续交互动作 */
export declare const WSAuthAction: Readonly<{
  readonly none: "none";
  readonly confirmForceBind: "confirmForceBind";
  readonly inputPassword: "inputPassword";
  readonly confirmOnDevice: "confirmOnDevice";
}>;
export type WSAuthAction = "none" | "confirmForceBind" | "inputPassword" | "confirmOnDevice";

/** 写/控操作完成时的真实确认等级，严禁将单向盲发伪装为已验证 */
export declare const WSConfirmationLevel: Readonly<{
  readonly written: "written";
  readonly acked: "acked";
  readonly replied: "replied";
  readonly verified: "verified";
}>;
export type WSConfirmationLevel = "written" | "acked" | "replied" | "verified";

/** 统一的生理与环境健康指标类型枚举 */
export declare const WSMetricType: Readonly<{
  readonly heartRate: "heartRate";
  readonly spO2: "spO2";
  readonly bloodPressure: "bloodPressure";
  readonly bloodGlucose: "bloodGlucose";
  readonly temperature: "temperature";
  readonly pressure: "pressure";
  readonly hrv: "hrv";
  readonly ecg: "ecg";
  readonly uricAcid: "uricAcid";
  readonly bloodLipid: "bloodLipid";
  readonly heatStress: "heatStress";
  readonly bodyEnergy: "bodyEnergy";
  readonly respiratoryRate: "respiratoryRate";
  readonly sleepApnea: "sleepApnea";
}>;
export type WSMetricType = "heartRate" | "spO2" | "bloodPressure" | "bloodGlucose" | "temperature" | "pressure" | "hrv" | "ecg" | "uricAcid" | "bloodLipid" | "heatStress" | "bodyEnergy" | "respiratoryRate" | "sleepApnea";

/** 健康记录产生来源模式 */
export declare const WSMeasureMode: Readonly<{
  readonly auto: "auto";
  readonly spot: "spot";
  readonly continuous: "continuous";
}>;
export type WSMeasureMode = "auto" | "spot" | "continuous";

/** 手动点测中断或失败原因 */
export declare const WSMeasureFailureReason: Readonly<{
  readonly notWearing: "notWearing";
  readonly motionArtifact: "motionArtifact";
  readonly deviceBusy: "deviceBusy";
  readonly timeout: "timeout";
  readonly aborted: "aborted";
  readonly protocolError: "protocolError";
}>;
export type WSMeasureFailureReason = "notWearing" | "motionArtifact" | "deviceBusy" | "timeout" | "aborted" | "protocolError";

/** 电池充电状态 */
export declare const WSChargingState: Readonly<{
  readonly notCharging: "notCharging";
  readonly charging: "charging";
  readonly full: "full";
  readonly unknown: "unknown";
}>;
export type WSChargingState = "notCharging" | "charging" | "full" | "unknown";

/** 生理性别（用于步长与基础代谢卡路里计算） */
export declare const WSGender: Readonly<{
  readonly male: "male";
  readonly female: "female";
  readonly other: "other";
}>;
export type WSGender = "male" | "female" | "other";

/** 佩戴手习惯 */
export declare const WSWearingWrist: Readonly<{
  readonly left: "left";
  readonly right: "right";
}>;
export type WSWearingWrist = "left" | "right";

/** 设备端日期展示顺序 */
export declare const WSDateFormat: Readonly<{
  readonly ymd: "ymd";
  readonly mdy: "mdy";
  readonly dmy: "dmy";
}>;
export type WSDateFormat = "ymd" | "mdy" | "dmy";

/** 温度显示单位 */
export declare const WSTemperatureUnit: Readonly<{
  readonly celsius: "celsius";
  readonly fahrenheit: "fahrenheit";
}>;
export type WSTemperatureUnit = "celsius" | "fahrenheit";

/** 血糖显示单位 */
export declare const WSBloodGlucoseUnit: Readonly<{
  readonly mmolL: "mmolL";
  readonly mgdL: "mgdL";
}>;
export type WSBloodGlucoseUnit = "mmolL" | "mgdL";

/** 血压显示单位 */
export declare const WSBloodPressureUnit: Readonly<{
  readonly mmHg: "mmHg";
  readonly kPa: "kPa";
}>;
export type WSBloodPressureUnit = "mmHg" | "kPa";

/** 尿酸显示单位 */
export declare const WSUricAcidUnit: Readonly<{
  readonly umolL: "umolL";
  readonly mgdL: "mgdL";
}>;
export type WSUricAcidUnit = "umolL" | "mgdL";

/** 血脂显示单位 */
export declare const WSBloodLipidUnit: Readonly<{
  readonly mmolL: "mmolL";
  readonly mgdL: "mgdL";
}>;
export type WSBloodLipidUnit = "mmolL" | "mgdL";

/** 统一设备界面语言枚举（对齐小程序 LanguageType.js 共 35 种语言，双向映射见 mappings-language.json） */
export declare const WSLanguage: Readonly<{
  readonly zhHans: "zhHans";
  readonly zhHant: "zhHant";
  readonly en: "en";
  readonly ja: "ja";
  readonly ko: "ko";
  readonly de: "de";
  readonly ru: "ru";
  readonly es: "es";
  readonly it: "it";
  readonly fr: "fr";
  readonly vi: "vi";
  readonly pt: "pt";
  readonly th: "th";
  readonly pl: "pl";
  readonly sv: "sv";
  readonly tr: "tr";
  readonly nl: "nl";
  readonly cs: "cs";
  readonly ar: "ar";
  readonly hu: "hu";
  readonly el: "el";
  readonly ro: "ro";
  readonly sk: "sk";
  readonly id: "id";
  readonly ptBr: "ptBr";
  readonly hr: "hr";
  readonly lt: "lt";
  readonly uk: "uk";
  readonly hi: "hi";
  readonly he: "he";
  readonly da: "da";
  readonly fa: "fa";
  readonly fi: "fi";
  readonly ms: "ms";
  readonly koKp: "koKp";
}>;
export type WSLanguage = "zhHans" | "zhHant" | "en" | "ja" | "ko" | "de" | "ru" | "es" | "it" | "fr" | "vi" | "pt" | "th" | "pl" | "sv" | "tr" | "nl" | "cs" | "ar" | "hu" | "el" | "ro" | "sk" | "id" | "ptBr" | "hr" | "lt" | "uk" | "hi" | "he" | "da" | "fa" | "fi" | "ms" | "koKp";

/** 周期性健康行为提醒类型 */
export declare const WSReminderType: Readonly<{
  readonly sedentary: "sedentary";
  readonly drinkWater: "drinkWater";
  readonly handWash: "handWash";
  readonly medication: "medication";
}>;
export type WSReminderType = "sedentary" | "drinkWater" | "handWash" | "medication";

/** 消息通知应用通道标准枚举（内部自动映射各协议开关位图） */
export declare const WSAppChannel: Readonly<{
  readonly phoneCall: "phoneCall";
  readonly sms: "sms";
  readonly wechat: "wechat";
  readonly qq: "qq";
  readonly whatsapp: "whatsapp";
  readonly facebook: "facebook";
  readonly messenger: "messenger";
  readonly instagram: "instagram";
  readonly twitter: "twitter";
  readonly telegram: "telegram";
  readonly line: "line";
  readonly skype: "skype";
  readonly kakaoTalk: "kakaoTalk";
  readonly snapchat: "snapchat";
  readonly linkedin: "linkedin";
  readonly tiktok: "tiktok";
  readonly youtube: "youtube";
  readonly gmail: "gmail";
  readonly outlook: "outlook";
  readonly calendar: "calendar";
  readonly dingTalk: "dingTalk";
  readonly feishu: "feishu";
  readonly wecom: "wecom";
  readonly other: "other";
}>;
export type WSAppChannel = "phoneCall" | "sms" | "wechat" | "qq" | "whatsapp" | "facebook" | "messenger" | "instagram" | "twitter" | "telegram" | "line" | "skype" | "kakaoTalk" | "snapchat" | "linkedin" | "tiktok" | "youtube" | "gmail" | "outlook" | "calendar" | "dingTalk" | "feishu" | "wecom" | "other";

/** 手机通话状态同步枚举 */
export declare const WSCallState: Readonly<{
  readonly incoming: "incoming";
  readonly answered: "answered";
  readonly rejected: "rejected";
  readonly ended: "ended";
  readonly missed: "missed";
}>;
export type WSCallState = "incoming" | "answered" | "rejected" | "ended" | "missed";

/** 手环侧触发的来电操作动作 */
export declare const WSCallAction: Readonly<{
  readonly answer: "answer";
  readonly reject: "reject";
  readonly mute: "mute";
}>;
export type WSCallAction = "answer" | "reject" | "mute";

/** 手机音乐播放状态 */
export declare const WSMusicPlayState: Readonly<{
  readonly paused: "paused";
  readonly playing: "playing";
  readonly stopped: "stopped";
}>;
export type WSMusicPlayState = "paused" | "playing" | "stopped";

/** 手环侧触发的音乐控制动作 */
export declare const WSMusicAction: Readonly<{
  readonly play: "play";
  readonly pause: "pause";
  readonly togglePlayPause: "togglePlayPause";
  readonly previous: "previous";
  readonly next: "next";
  readonly volumeUp: "volumeUp";
  readonly volumeDown: "volumeDown";
}>;
export type WSMusicAction = "play" | "pause" | "togglePlayPause" | "previous" | "next" | "volumeUp" | "volumeDown";

/** 统一气象状况编码 */
export declare const WSWeatherCode: Readonly<{
  readonly clear: "clear";
  readonly partlyCloudy: "partlyCloudy";
  readonly cloudy: "cloudy";
  readonly overcast: "overcast";
  readonly lightRain: "lightRain";
  readonly moderateRain: "moderateRain";
  readonly heavyRain: "heavyRain";
  readonly thunderstorm: "thunderstorm";
  readonly sleet: "sleet";
  readonly lightSnow: "lightSnow";
  readonly heavySnow: "heavySnow";
  readonly fog: "fog";
  readonly haze: "haze";
  readonly sandstorm: "sandstorm";
  readonly windy: "windy";
  readonly unknown: "unknown";
}>;
export type WSWeatherCode = "clear" | "partlyCloudy" | "cloudy" | "overcast" | "lightRain" | "moderateRain" | "heavyRain" | "thunderstorm" | "sleet" | "lightSnow" | "heavySnow" | "fog" | "haze" | "sandstorm" | "windy" | "unknown";

/** 统一运动锻炼类型枚举（严格对齐 Android CSSportInfo 与小程序 WSSportType 的 1..221 整型编码，三家双向转换见 mappings-sport.json） */
export declare const WSSportType: Readonly<{
  readonly unknown: 0;
  readonly SPORT_TYPE_UNKNOWN: 0;
  readonly gpsWalking: 1;
  readonly SPORT_TYPE_GPS_WALKING: 1;
  readonly gpsRunning: 2;
  readonly SPORT_TYPE_GPS_RUNNING: 2;
  readonly gpsCycling: 3;
  readonly SPORT_TYPE_GPS_CYCLING: 3;
  readonly gpsTrailRunning: 4;
  readonly SPORT_TYPE_GPS_TRAIL_RUNNING: 4;
  readonly gpsOnFoot: 5;
  readonly SPORT_TYPE_GPS_ON_FOOT: 5;
  readonly walking: 6;
  readonly SPORT_TYPE_WALKING: 6;
  readonly running: 7;
  readonly SPORT_TYPE_RUNNING: 7;
  readonly cycling: 8;
  readonly SPORT_TYPE_CYCLING: 8;
  readonly skipping: 9;
  readonly SPORT_TYPE_SKIPPING: 9;
  readonly badminton: 10;
  readonly SPORT_TYPE_BADMINTON: 10;
  readonly basketball: 11;
  readonly SPORT_TYPE_BASKETBALL: 11;
  readonly football: 12;
  readonly SPORT_TYPE_FOOTBALL: 12;
  readonly swimming: 13;
  readonly SPORT_TYPE_SWIMMING: 13;
  readonly climbing: 14;
  readonly SPORT_TYPE_CLIMBING: 14;
  readonly tennis: 15;
  readonly SPORT_TYPE_TENNIS: 15;
  readonly rugby: 16;
  readonly SPORT_TYPE_RUGBY: 16;
  readonly golf: 17;
  readonly SPORT_TYPE_GOLF: 17;
  readonly yoga: 18;
  readonly SPORT_TYPE_YOGA: 18;
  readonly fitness: 19;
  readonly SPORT_TYPE_FITNESS: 19;
  readonly baseball: 20;
  readonly SPORT_TYPE_BASEBALL: 20;
  readonly elliptical: 21;
  readonly SPORT_TYPE_ELLIPTICAL: 21;
  readonly indoorCycling: 22;
  readonly SPORT_TYPE_INDOOR_CYCLING: 22;
  readonly freeTraining: 23;
  readonly SPORT_TYPE_FREE_TRAINING: 23;
  readonly rowingMachine: 24;
  readonly SPORT_TYPE_ROWING_MACHINE: 24;
  readonly waterPolo: 25;
  readonly SPORT_TYPE_WATER_POLO: 25;
  readonly otherWaterSports: 26;
  readonly SPORT_TYPE_OTHER_WATER_SPORTS: 26;
  readonly paddleBoarding: 27;
  readonly SPORT_TYPE_PADDLE_BOARDING: 27;
  readonly waterSkiing: 28;
  readonly SPORT_TYPE_WATER_SKIING: 28;
  readonly kayaking: 29;
  readonly SPORT_TYPE_KAYAKING: 29;
  readonly powerboating: 30;
  readonly SPORT_TYPE_POWERBOATING: 30;
  readonly finswimming: 31;
  readonly SPORT_TYPE_FINSWIMMING: 31;
  readonly diving: 32;
  readonly SPORT_TYPE_DIVING: 32;
  readonly artisticSwimming: 33;
  readonly SPORT_TYPE_ARTISTIC_SWIMMING: 33;
  readonly snorkeling: 34;
  readonly SPORT_TYPE_SNORKELING: 34;
  readonly kitesurfing: 35;
  readonly SPORT_TYPE_KITESURFING: 35;
  readonly openWaterSwim: 36;
  readonly SPORT_TYPE_OPEN_WATER_SWIM: 36;
  readonly rockClimbing: 37;
  readonly SPORT_TYPE_ROCK_CLIMBING: 37;
  readonly skateboarding: 38;
  readonly SPORT_TYPE_SKATEBOARDING: 38;
  readonly rollerSkating: 39;
  readonly SPORT_TYPE_ROLLER_SKATING: 39;
  readonly parkour: 40;
  readonly SPORT_TYPE_PARKOUR: 40;
  readonly atv: 41;
  readonly SPORT_TYPE_ATV: 41;
  readonly paragliding: 42;
  readonly SPORT_TYPE_PARAGLIDING: 42;
  readonly triathlon: 43;
  readonly SPORT_TYPE_TRIATHLON: 43;
  readonly trailRunning: 44;
  readonly SPORT_TYPE_TRAIL_RUNNING: 44;
  readonly kabaddi: 45;
  readonly SPORT_TYPE_KABADDI: 45;
  readonly stairClimber: 46;
  readonly SPORT_TYPE_STAIR_CLIMBER: 46;
  readonly stairClimbing: 47;
  readonly SPORT_TYPE_STAIR_CLIMBING: 47;
  readonly stepper: 48;
  readonly SPORT_TYPE_STEPPER: 48;
  readonly coreTraining: 49;
  readonly SPORT_TYPE_CORE_TRAINING: 49;
  readonly flexibility: 50;
  readonly SPORT_TYPE_FLEXIBILITY: 50;
  readonly pilates: 51;
  readonly SPORT_TYPE_PILATES: 51;
  readonly gymnastics: 52;
  readonly SPORT_TYPE_GYMNASTICS: 52;
  readonly stretching: 53;
  readonly SPORT_TYPE_STRETCHING: 53;
  readonly strength: 54;
  readonly SPORT_TYPE_STRENGTH: 54;
  readonly crossTraining: 55;
  readonly SPORT_TYPE_CROSS_TRAINING: 55;
  readonly aerobics: 56;
  readonly SPORT_TYPE_AEROBICS: 56;
  readonly physicalTraining: 57;
  readonly SPORT_TYPE_PHYSICAL_TRAINING: 57;
  readonly wallBall: 58;
  readonly SPORT_TYPE_WALL_BALL: 58;
  readonly dumbbells: 59;
  readonly SPORT_TYPE_DUMBBELLS: 59;
  readonly barbell: 60;
  readonly SPORT_TYPE_BARBELL: 60;
  readonly deadlift: 61;
  readonly SPORT_TYPE_DEADLIFT: 61;
  readonly upperBody: 62;
  readonly SPORT_TYPE_UPPER_BODY: 62;
  readonly sitUps: 63;
  readonly SPORT_TYPE_SIT_UPS: 63;
  readonly functionalTraining: 64;
  readonly SPORT_TYPE_FUNCTIONAL_TRAINING: 64;
  readonly burpee: 65;
  readonly SPORT_TYPE_BURPEE: 65;
  readonly back: 66;
  readonly SPORT_TYPE_BACK: 66;
  readonly lowerBody: 67;
  readonly SPORT_TYPE_LOWER_BODY: 67;
  readonly abs: 68;
  readonly SPORT_TYPE_ABS: 68;
  readonly hiit: 69;
  readonly SPORT_TYPE_HIIT: 69;
  readonly indoorWalking: 70;
  readonly SPORT_TYPE_INDOOR_WALKING: 70;
  readonly indoorRunning: 71;
  readonly SPORT_TYPE_INDOOR_RUNNING: 71;
  readonly weightlifting: 72;
  readonly SPORT_TYPE_WEIGHTLIFTING: 72;
  readonly squareDancing: 73;
  readonly SPORT_TYPE_SQUARE_DANCING: 73;
  readonly bellyDance: 74;
  readonly SPORT_TYPE_BELLY_DANCE: 74;
  readonly ballet: 75;
  readonly SPORT_TYPE_BALLET: 75;
  readonly zumba: 76;
  readonly SPORT_TYPE_ZUMBA: 76;
  readonly latinDance: 77;
  readonly SPORT_TYPE_LATIN_DANCE: 77;
  readonly streetDance: 78;
  readonly SPORT_TYPE_STREET_DANCE: 78;
  readonly folkDance: 79;
  readonly SPORT_TYPE_FOLK_DANCE: 79;
  readonly jazzDance: 80;
  readonly SPORT_TYPE_JAZZ_DANCE: 80;
  readonly boxing: 81;
  readonly SPORT_TYPE_BOXING: 81;
  readonly wrestling: 82;
  readonly SPORT_TYPE_WRESTLING: 82;
  readonly martialArts: 83;
  readonly SPORT_TYPE_MARTIAL_ARTS: 83;
  readonly taiChi: 84;
  readonly SPORT_TYPE_TAI_CHI: 84;
  readonly muayThai: 85;
  readonly SPORT_TYPE_MUAY_THAI: 85;
  readonly judo: 86;
  readonly SPORT_TYPE_JUDO: 86;
  readonly taekwondo: 87;
  readonly SPORT_TYPE_TAEKWONDO: 87;
  readonly karate: 88;
  readonly SPORT_TYPE_KARATE: 88;
  readonly kickboxing: 89;
  readonly SPORT_TYPE_KICKBOXING: 89;
  readonly fencing: 90;
  readonly SPORT_TYPE_FENCING: 90;
  readonly kendo: 91;
  readonly SPORT_TYPE_KENDO: 91;
  readonly volleyball: 92;
  readonly SPORT_TYPE_VOLLEYBALL: 92;
  readonly softball: 93;
  readonly SPORT_TYPE_SOFTBALL: 93;
  readonly hockey: 94;
  readonly SPORT_TYPE_HOCKEY: 94;
  readonly tableTennis: 95;
  readonly SPORT_TYPE_TABLE_TENNIS: 95;
  readonly cricket: 96;
  readonly SPORT_TYPE_CRICKET: 96;
  readonly handball: 97;
  readonly SPORT_TYPE_HANDBALL: 97;
  readonly squash: 98;
  readonly SPORT_TYPE_SQUASH: 98;
  readonly billiards: 99;
  readonly SPORT_TYPE_BILLIARDS: 99;
  readonly shuttlecock: 100;
  readonly SPORT_TYPE_SHUTTLECOCK: 100;
  readonly beachSoccer: 101;
  readonly SPORT_TYPE_BEACH_SOCCER: 101;
  readonly beachVolleyball: 102;
  readonly SPORT_TYPE_BEACH_VOLLEYBALL: 102;
  readonly sepakTakraw: 103;
  readonly SPORT_TYPE_SEPAK_TAKRAW: 103;
  readonly bowling: 104;
  readonly SPORT_TYPE_BOWLING: 104;
  readonly iceSkating: 105;
  readonly SPORT_TYPE_ICE_SKATING: 105;
  readonly curling: 106;
  readonly SPORT_TYPE_CURLING: 106;
  readonly otherWinterSports: 107;
  readonly SPORT_TYPE_OTHER_WINTER_SPORTS: 107;
  readonly snowmobile: 108;
  readonly SPORT_TYPE_SNOWMOBILE: 108;
  readonly iceHockey: 109;
  readonly SPORT_TYPE_ICE_HOCKEY: 109;
  readonly bobsleigh: 110;
  readonly SPORT_TYPE_BOBSLEIGH: 110;
  readonly sledding: 111;
  readonly SPORT_TYPE_SLEDDING: 111;
  readonly skiing: 112;
  readonly SPORT_TYPE_SKIING: 112;
  readonly archery: 113;
  readonly SPORT_TYPE_ARCHERY: 113;
  readonly darts: 114;
  readonly SPORT_TYPE_DARTS: 114;
  readonly tugOfWar: 115;
  readonly SPORT_TYPE_TUG_OF_WAR: 115;
  readonly hulaHoop: 116;
  readonly SPORT_TYPE_HULA_HOOP: 116;
  readonly kiteFlying: 117;
  readonly SPORT_TYPE_KITE_FLYING: 117;
  readonly houseRiding: 118;
  readonly SPORT_TYPE_HOUSE_RIDING: 118;
  readonly frisbee: 119;
  readonly SPORT_TYPE_FRISBEE: 119;
  readonly fishing: 120;
  readonly SPORT_TYPE_FISHING: 120;
  readonly athletics: 121;
  readonly SPORT_TYPE_ATHLETICS: 121;
  readonly autoRacing: 122;
  readonly SPORT_TYPE_AUTO_RACING: 122;
  readonly outdoorRunning: 123;
  readonly SPORT_TYPE_OUTDOOR_RUNNING: 123;
  readonly outdoorWalk: 124;
  readonly SPORT_TYPE_OUTDOOR_WALK: 124;
  readonly gymBall: 125;
  readonly SPORT_TYPE_GYM_BALL: 125;
  readonly squatTraining: 126;
  readonly SPORT_TYPE_SQUAT_TRAINING: 126;
  readonly dance: 127;
  readonly SPORT_TYPE_DANCE: 127;
  readonly sports: 128;
  readonly SPORT_TYPE_SPORTS: 128;
  readonly balls: 129;
  readonly SPORT_TYPE_BALLS: 129;
  readonly fitnessGame: 130;
  readonly SPORT_TYPE_FITNESS_GAME: 130;
  readonly freeTime: 131;
  readonly SPORT_TYPE_FREE_TIME: 131;
  readonly floorExercise: 132;
  readonly SPORT_TYPE_FLOOR_EXERCISE: 132;
  readonly horizontalbar: 133;
  readonly SPORT_TYPE_HORIZONTALBAR: 133;
  readonly parallelbars: 134;
  readonly SPORT_TYPE_PARALLELBARS: 134;
  readonly trampoline: 135;
  readonly SPORT_TYPE_TRAMPOLINE: 135;
  readonly marathon: 136;
  readonly SPORT_TYPE_MARATHON: 136;
  readonly pushUps: 137;
  readonly SPORT_TYPE_PUSH_UPS: 137;
  readonly baseballSoftball: 138;
  readonly SPORT_TYPE_BASEBALL_SOFTBALL: 138;
  readonly rowing: 139;
  readonly SPORT_TYPE_ROWING: 139;
  readonly strongwalk: 140;
  readonly SPORT_TYPE_STRONGWALK: 140;
  readonly treadmill: 141;
  readonly SPORT_TYPE_TREADMILL: 141;
  readonly racewalking: 142;
  readonly SPORT_TYPE_RACEWALKING: 142;
  readonly mountainbiking: 143;
  readonly SPORT_TYPE_MOUNTAINBIKING: 143;
  readonly bmx: 144;
  readonly SPORT_TYPE_BMX: 144;
  readonly orienteering: 145;
  readonly SPORT_TYPE_ORIENTEERING: 145;
  readonly hunt: 146;
  readonly SPORT_TYPE_HUNT: 146;
  readonly motocross: 147;
  readonly SPORT_TYPE_MOTOCROSS: 147;
  readonly spinningbike: 148;
  readonly SPORT_TYPE_SPINNINGBIKE: 148;
  readonly indoorfitness: 149;
  readonly SPORT_TYPE_INDOORFITNESS: 149;
  readonly mixedaerobic: 150;
  readonly SPORT_TYPE_MIXEDAEROBIC: 150;
  readonly groupgymnastics: 151;
  readonly SPORT_TYPE_GROUPGYMNASTICS: 151;
  readonly steppingtraining: 152;
  readonly SPORT_TYPE_STEPPINGTRAINING: 152;
  readonly battlerope: 153;
  readonly SPORT_TYPE_BATTLEROPE: 153;
  readonly ballroomdancing: 154;
  readonly SPORT_TYPE_BALLROOMDANCING: 154;
  readonly hiphopdance: 155;
  readonly SPORT_TYPE_HIPHOPDANCE: 155;
  readonly poledancing: 156;
  readonly SPORT_TYPE_POLEDANCING: 156;
  readonly breakdance: 157;
  readonly SPORT_TYPE_BREAKDANCE: 157;
  readonly moderndance: 158;
  readonly SPORT_TYPE_MODERNDANCE: 158;
  readonly disco: 159;
  readonly SPORT_TYPE_DISCO: 159;
  readonly tapdance: 160;
  readonly SPORT_TYPE_TAPDANCE: 160;
  readonly jujitsu: 161;
  readonly SPORT_TYPE_JUJITSU: 161;
  readonly croquet: 162;
  readonly SPORT_TYPE_CROQUET: 162;
  readonly polo: 163;
  readonly SPORT_TYPE_POLO: 163;
  readonly dodgeball: 164;
  readonly SPORT_TYPE_DODGEBALL: 164;
  readonly indoorsoccer: 165;
  readonly SPORT_TYPE_INDOORSOCCER: 165;
  readonly sandbagball: 166;
  readonly SPORT_TYPE_SANDBAGBALL: 166;
  readonly bocceball: 167;
  readonly SPORT_TYPE_BOCCEBALL: 167;
  readonly jaileyball: 168;
  readonly SPORT_TYPE_JAILEYBALL: 168;
  readonly dragonboat: 169;
  readonly SPORT_TYPE_DRAGONBOAT: 169;
  readonly drifting: 170;
  readonly SPORT_TYPE_DRIFTING: 170;
  readonly waterskiing: 171;
  readonly SPORT_TYPE_WATERSKIING: 171;
  readonly snowboarding: 172;
  readonly SPORT_TYPE_SNOWBOARDING: 172;
  readonly snowboard: 173;
  readonly SPORT_TYPE_SNOWBOARD: 173;
  readonly alpineskiing: 174;
  readonly SPORT_TYPE_ALPINESKIING: 174;
  readonly crosscountryskiing: 175;
  readonly SPORT_TYPE_CROSSCOUNTRYSKIING: 175;
  readonly orienteeringski: 176;
  readonly SPORT_TYPE_ORIENTEERINGSKI: 176;
  readonly bathlon: 177;
  readonly SPORT_TYPE_BATHLON: 177;
  readonly indoorskating: 178;
  readonly SPORT_TYPE_INDOORSKATING: 178;
  readonly snowshoeing: 179;
  readonly SPORT_TYPE_SNOWSHOEING: 179;
  readonly shuttlecockkicking: 180;
  readonly SPORT_TYPE_SHUTTLECOCKKICKING: 180;
  readonly esports: 181;
  readonly SPORT_TYPE_ESPORTS: 181;
  readonly wanderingmachine: 182;
  readonly SPORT_TYPE_WANDERINGMACHINE: 182;
  readonly swing: 183;
  readonly SPORT_TYPE_SWING: 183;
  readonly shuffleboard: 184;
  readonly SPORT_TYPE_SHUFFLEBOARD: 184;
  readonly tablesoccer: 185;
  readonly SPORT_TYPE_TABLESOCCER: 185;
  readonly somatosensorygame: 186;
  readonly SPORT_TYPE_SOMATOSENSORYGAME: 186;
  readonly internationalchess: 187;
  readonly SPORT_TYPE_INTERNATIONALCHESS: 187;
  readonly draughts: 188;
  readonly SPORT_TYPE_DRAUGHTS: 188;
  readonly go: 189;
  readonly SPORT_TYPE_GO: 189;
  readonly bridge: 190;
  readonly SPORT_TYPE_BRIDGE: 190;
  readonly boardgame: 191;
  readonly SPORT_TYPE_BOARDGAME: 191;
  readonly climbingthestairs: 192;
  readonly SPORT_TYPE_CLIMBINGTHESTAIRS: 192;
  readonly drive: 193;
  readonly SPORT_TYPE_DRIVE: 193;
  readonly seatedpush: 194;
  readonly SPORT_TYPE_SEATEDPUSH: 194;
  readonly seatedchestpress: 195;
  readonly SPORT_TYPE_SEATEDCHESTPRESS: 195;
  readonly fullspeedrun: 196;
  readonly SPORT_TYPE_FULLSPEEDRUN: 196;
  readonly variablespeedrun: 197;
  readonly SPORT_TYPE_VARIABLESPEEDRUN: 197;
  readonly raceriding: 198;
  readonly SPORT_TYPE_RACERIDING: 198;
  readonly militarychess: 199;
  readonly SPORT_TYPE_MILITARYCHESS: 199;
  readonly mahjong: 200;
  readonly SPORT_TYPE_MAHJONG: 200;
  readonly poker: 201;
  readonly SPORT_TYPE_POKER: 201;
  readonly gobang: 202;
  readonly SPORT_TYPE_GOBANG: 202;
  readonly chinesechess: 203;
  readonly SPORT_TYPE_CHINESECHESS: 203;
  readonly highjump: 204;
  readonly SPORT_TYPE_HIGHJUMP: 204;
  readonly longjump: 205;
  readonly SPORT_TYPE_LONGJUMP: 205;
  readonly spinningtop: 206;
  readonly SPORT_TYPE_SPINNINGTOP: 206;
  readonly surfing: 207;
  readonly SPORT_TYPE_SURFING: 207;
  readonly kettlebellTraining: 208;
  readonly SPORT_TYPE_KETTLEBELL_TRAINING: 208;
  readonly indoorSurfing: 209;
  readonly SPORT_TYPE_INDOOR_SURFING: 209;
  readonly versusGame: 210;
  readonly SPORT_TYPE_VERSUS_GAME: 210;
  readonly sailingSports: 211;
  readonly SPORT_TYPE_SAILING_SPORTS: 211;
  readonly plankSupport: 212;
  readonly SPORT_TYPE_PLANK_SUPPORT: 212;
  readonly outdoorTrekking: 213;
  readonly SPORT_TYPE_OUTDOOR_TREKKING: 213;
  readonly poolSwimming: 214;
  readonly SPORT_TYPE_POOL_SWIMMING: 214;
  readonly scooter: 215;
  readonly SPORT_TYPE_SCOOTER: 215;
  readonly mma: 216;
  readonly SPORT_TYPE_MMA: 216;
  readonly lacrosse: 217;
  readonly SPORT_TYPE_LACROSSE: 217;
  readonly parachuting: 218;
  readonly SPORT_TYPE_PARACHUTING: 218;
  readonly bungeeJumping: 219;
  readonly SPORT_TYPE_BUNGEE_JUMPING: 219;
  readonly obstacleRace: 220;
  readonly SPORT_TYPE_OBSTACLE_RACE: 220;
  readonly breathTraining: 221;
  readonly SPORT_TYPE_BREATH_TRAINING: 221;
}>;
export type WSSportType = 0 | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 | 9 | 10 | 11 | 12 | 13 | 14 | 15 | 16 | 17 | 18 | 19 | 20 | 21 | 22 | 23 | 24 | 25 | 26 | 27 | 28 | 29 | 30 | 31 | 32 | 33 | 34 | 35 | 36 | 37 | 38 | 39 | 40 | 41 | 42 | 43 | 44 | 45 | 46 | 47 | 48 | 49 | 50 | 51 | 52 | 53 | 54 | 55 | 56 | 57 | 58 | 59 | 60 | 61 | 62 | 63 | 64 | 65 | 66 | 67 | 68 | 69 | 70 | 71 | 72 | 73 | 74 | 75 | 76 | 77 | 78 | 79 | 80 | 81 | 82 | 83 | 84 | 85 | 86 | 87 | 88 | 89 | 90 | 91 | 92 | 93 | 94 | 95 | 96 | 97 | 98 | 99 | 100 | 101 | 102 | 103 | 104 | 105 | 106 | 107 | 108 | 109 | 110 | 111 | 112 | 113 | 114 | 115 | 116 | 117 | 118 | 119 | 120 | 121 | 122 | 123 | 124 | 125 | 126 | 127 | 128 | 129 | 130 | 131 | 132 | 133 | 134 | 135 | 136 | 137 | 138 | 139 | 140 | 141 | 142 | 143 | 144 | 145 | 146 | 147 | 148 | 149 | 150 | 151 | 152 | 153 | 154 | 155 | 156 | 157 | 158 | 159 | 160 | 161 | 162 | 163 | 164 | 165 | 166 | 167 | 168 | 169 | 170 | 171 | 172 | 173 | 174 | 175 | 176 | 177 | 178 | 179 | 180 | 181 | 182 | 183 | 184 | 185 | 186 | 187 | 188 | 189 | 190 | 191 | 192 | 193 | 194 | 195 | 196 | 197 | 198 | 199 | 200 | 201 | 202 | 203 | 204 | 205 | 206 | 207 | 208 | 209 | 210 | 211 | 212 | 213 | 214 | 215 | 216 | 217 | 218 | 219 | 220 | 221;

/** 设备端运动会话运行状态 */
export declare const WSSportRunState: Readonly<{
  readonly idle: "idle";
  readonly running: "running";
  readonly paused: "paused";
  readonly ended: "ended";
}>;
export type WSSportRunState = "idle" | "running" | "paused" | "ended";

/** JW 协议离散睡眠状态跳变点原始模式码（仅小程序端同步 JW 设备时对外产出，Android/iOS/Flutter 在内部落表合并为 WSSleepSession） */
export declare const WSSleepPointMode: Readonly<{
  readonly light: 1;
  readonly deep: 2;
  readonly awake: 3;
  readonly rem: 4;
}>;
export type WSSleepPointMode = 1 | 2 | 3 | 4;

/** 标准睡眠分期类型 */
export declare const WSSleepStageType: Readonly<{
  readonly awake: "awake";
  readonly light: "light";
  readonly deep: "deep";
  readonly rem: "rem";
}>;
export type WSSleepStageType = "awake" | "light" | "deep" | "rem";

/** 血糖测量餐前/餐后状态标记 */
export declare const WSMealState: Readonly<{
  readonly unspecified: "unspecified";
  readonly fasting: "fasting";
  readonly beforeMeal: "beforeMeal";
  readonly afterMeal: "afterMeal";
}>;
export type WSMealState = "unspecified" | "fasting" | "beforeMeal" | "afterMeal";

/** 多设备群发时跳过某台设备的原因 */
export declare const WSBroadcastSkipReason: Readonly<{
  readonly notReady: "notReady";
  readonly unsupported: "unsupported";
}>;
export type WSBroadcastSkipReason = "notReady" | "unsupported";

/** 历史记录查询时间排序方向 */
export declare const WSSortOrder: Readonly<{
  readonly asc: "asc";
  readonly desc: "desc";
}>;
export type WSSortOrder = "asc" | "desc";

/** SDK 日志与帧级 Trace 输出级别 */
export declare const WSLogLevel: Readonly<{
  readonly none: "none";
  readonly error: "error";
  readonly warn: "warn";
  readonly info: "info";
  readonly frameTrace: "frameTrace";
}>;
export type WSLogLevel = "none" | "error" | "warn" | "info" | "frameTrace";

/** 设备主控芯片平台类型（广播或固件查询获得，供后续 OTA 升级路由） */
export declare const WSMcuPlatform: Readonly<{
  readonly unknown: "unknown";
  readonly realtek: "realtek";
  readonly nordic: "nordic";
  readonly goodix: "goodix";
  readonly jieli: "jieli";
  readonly bluetrum: "bluetrum";
  readonly huntersun: "huntersun";
  readonly sifli: "sifli";
}>;
export type WSMcuPlatform = "unknown" | "realtek" | "nordic" | "goodix" | "jieli" | "bluetrum" | "huntersun" | "sifli";

/** 设备震动马达强度档位 */
export declare const WSVibrationLevel: Readonly<{
  readonly off: "off";
  readonly weak: "weak";
  readonly medium: "medium";
  readonly strong: "strong";
}>;
export type WSVibrationLevel = "off" | "weak" | "medium" | "strong";

/** 无屏戒指/手环/眼镜的 LED 指示灯效模式 */
export declare const WSLightEffect: Readonly<{
  readonly off: "off";
  readonly solid: "solid";
  readonly breathing: "breathing";
  readonly flashing: "flashing";
  readonly red: "red";
  readonly green: "green";
  readonly blue: "blue";
}>;
export type WSLightEffect = "off" | "solid" | "breathing" | "flashing" | "red" | "green" | "blue";

/** 戒指/眼镜手势触发物理方式 */
export declare const WSTouchControlMode: Readonly<{
  readonly touch: "touch";
  readonly tap: "tap";
}>;
export type WSTouchControlMode = "touch" | "tap";

/** 戒指/眼镜触控远程控制手机的目标应用场景 */
export declare const WSRemoteControlTarget: Readonly<{
  readonly none: "none";
  readonly camera: "camera";
  readonly shortVideo: "shortVideo";
  readonly mediaPlayer: "mediaPlayer";
  readonly ebook: "ebook";
  readonly slides: "slides";
}>;
export type WSRemoteControlTarget = "none" | "camera" | "shortVideo" | "mediaPlayer" | "ebook" | "slides";

/** 阅读器远控翻页方向模式 */
export declare const WSEbookPageDirection: Readonly<{
  readonly upDown: "upDown";
  readonly leftRight: "leftRight";
  readonly other: "other";
}>;
export type WSEbookPageDirection = "upDown" | "leftRight" | "other";

/** 设备出厂激活状态 */
export declare const WSActivationState: Readonly<{
  readonly notActivated: "notActivated";
  readonly activating: "activating";
  readonly activated: "activated";
}>;
export type WSActivationState = "notActivated" | "activating" | "activated";

/** 端侧麦克风录音运行状态 */
export declare const WSRecordingState: Readonly<{
  readonly idle: "idle";
  readonly recording: "recording";
  readonly paused: "paused";
}>;
export type WSRecordingState = "idle" | "recording" | "paused";

/** 端侧录音存储或流传输音频编码格式 */
export declare const WSAudioFormat: Readonly<{
  readonly opus: "opus";
  readonly mp3: "mp3";
  readonly wav: "wav";
  readonly pcm: "pcm";
}>;
export type WSAudioFormat = "opus" | "mp3" | "wav" | "pcm";

export type WSErrorCode = "NOT_INITIALIZED" | "CLIENT_DISPOSED" | "SESSION_DISPOSED" | "SESSION_LIMIT_REACHED" | "NOT_CONNECTED" | "NOT_READY" | "BLE_UNSUPPORTED" | "BLE_POWERED_OFF" | "BLE_UNAUTHORIZED" | "DEVICE_IN_USE" | "CONNECT_TIMEOUT" | "CONNECT_CANCELLED" | "GATT_SETUP_FAILED" | "TRANSPORT_DISCONNECTED" | "AUTH_REJECTED" | "BIND_CONFIRM_TIMEOUT" | "CONFIRMATION_REQUIRED" | "INVALID_ARGUMENT" | "FEATURE_NOT_SUPPORTED" | "SDK_NOT_IMPLEMENTED" | "QUEUE_FULL" | "WRITE_FAILED" | "L1_ACK_TIMEOUT" | "DEVICE_NACK_OR_BUSY" | "REPLY_TIMEOUT" | "PROTOCOL_DECODE_ERROR" | "SYNC_BUSY" | "MEASURE_NOT_WORN" | "MEASURE_CANCELLED_BY_DEVICE" | "MEASURE_FAILED" | "MEASURE_TIMEOUT" | "STORAGE_IO_ERROR" | "COMMIT_HOOK_FAILED";
export declare const WSErrorCode: Readonly<{
  readonly NOT_INITIALIZED: "NOT_INITIALIZED";
  readonly CLIENT_DISPOSED: "CLIENT_DISPOSED";
  readonly SESSION_DISPOSED: "SESSION_DISPOSED";
  readonly SESSION_LIMIT_REACHED: "SESSION_LIMIT_REACHED";
  readonly NOT_CONNECTED: "NOT_CONNECTED";
  readonly NOT_READY: "NOT_READY";
  readonly BLE_UNSUPPORTED: "BLE_UNSUPPORTED";
  readonly BLE_POWERED_OFF: "BLE_POWERED_OFF";
  readonly BLE_UNAUTHORIZED: "BLE_UNAUTHORIZED";
  readonly DEVICE_IN_USE: "DEVICE_IN_USE";
  readonly CONNECT_TIMEOUT: "CONNECT_TIMEOUT";
  readonly CONNECT_CANCELLED: "CONNECT_CANCELLED";
  readonly GATT_SETUP_FAILED: "GATT_SETUP_FAILED";
  readonly TRANSPORT_DISCONNECTED: "TRANSPORT_DISCONNECTED";
  readonly AUTH_REJECTED: "AUTH_REJECTED";
  readonly BIND_CONFIRM_TIMEOUT: "BIND_CONFIRM_TIMEOUT";
  readonly CONFIRMATION_REQUIRED: "CONFIRMATION_REQUIRED";
  readonly INVALID_ARGUMENT: "INVALID_ARGUMENT";
  readonly FEATURE_NOT_SUPPORTED: "FEATURE_NOT_SUPPORTED";
  readonly SDK_NOT_IMPLEMENTED: "SDK_NOT_IMPLEMENTED";
  readonly QUEUE_FULL: "QUEUE_FULL";
  readonly WRITE_FAILED: "WRITE_FAILED";
  readonly L1_ACK_TIMEOUT: "L1_ACK_TIMEOUT";
  readonly DEVICE_NACK_OR_BUSY: "DEVICE_NACK_OR_BUSY";
  readonly REPLY_TIMEOUT: "REPLY_TIMEOUT";
  readonly PROTOCOL_DECODE_ERROR: "PROTOCOL_DECODE_ERROR";
  readonly SYNC_BUSY: "SYNC_BUSY";
  readonly MEASURE_NOT_WORN: "MEASURE_NOT_WORN";
  readonly MEASURE_CANCELLED_BY_DEVICE: "MEASURE_CANCELLED_BY_DEVICE";
  readonly MEASURE_FAILED: "MEASURE_FAILED";
  readonly MEASURE_TIMEOUT: "MEASURE_TIMEOUT";
  readonly STORAGE_IO_ERROR: "STORAGE_IO_ERROR";
  readonly COMMIT_HOOK_FAILED: "COMMIT_HOOK_FAILED";
}>;

export declare class WSError extends Error {
  readonly code: WSErrorCode;
  readonly codeNumber: number;
  readonly retryable: boolean;
  readonly deviceId: string | null;
  readonly cause?: unknown;
  constructor(code: WSErrorCode, message?: string, options?: { deviceId?: string | null; cause?: unknown; retryable?: boolean });
  toJSON(): Record<string, unknown>;
}

/** 穿戴设备物理外观与尺寸元数据（如戒指广播或设置中携带的颜色编码与戒圈尺寸号） */
export interface WSDeviceAppearance {
  /** 外观颜色编码 */
  colorCode?: number | null;
  /** 物理尺寸编码（如戒圈尺寸 6..14） */
  sizeCode?: number | null;
}

/** SDK 统一结构化日志与帧级诊断条目 */
export interface WSLogEntry {
  /** Unix 毫秒时间戳 */
  timestampMs: number;
  /** 日志级别 */
  level: WSLogLevel;
  /** 模块标签（transport / channel / session / sync） */
  tag: string;
  /** 关联设备会话标识 */
  sessionKey?: string | null;
  /** 内部物理连接代次号 */
  generationId?: number | null;
  /** 日志正文 */
  message: string;
  /** 可选原始帧十六进制串（用于日志排查与问题定位） */
  frameHex?: string | null;
  /** 'tx' | 'rx' | null */
  direction?: string | null;
}

/** WSBleClient 初始化配置 */
export interface WSClientConfig {
  /** 最大同时活跃连接设备数上限 */
  maxConnectedDevices?: number;
  /** 允许同时执行的大吞吐数据同步任务数（建议 1..2） */
  maxConcurrentBulkTasks?: number;
  /** Android/iOS/Flutter 自定义 ws_watch.db 文件路径；不传使用应用支持目录默认路径；小程序忽略 */
  databasePath?: string | null;
  /** 是否启用内存虚拟设备传输后端 */
  enableSimulation?: boolean;
  /** 最低日志输出级别 */
  logLevel?: WSLogLevel;
}

/** 蓝牙扫描参数 */
export interface WSScanOptions {
  /** 扫描自动停止毫秒数；传 0 表示持续扫描直到手动 stopScan 或建连挂起 */
  timeoutMs?: number;
  /** 可选仅筛选指定设备协议类型（jw / cv / cm）；不传默认识别全部类型 */
  vendors?: ReadonlySet<WSVendor> | WSVendor[] | null;
  /** 可选仅筛选指定设备形态（如仅扫 ring 或 watch） */
  deviceTypes?: ReadonlySet<WSDeviceType> | WSDeviceType[] | null;
  /** 是否允许重复上报同一外设以实时刷新 RSSI */
  allowDuplicates?: boolean;
}

/** 扫描识别出的候选穿戴设备 */
export interface WSScanDevice {
  /** 平台蓝牙连接句柄（Android 为 MAC；iOS/小程序为外设 UUID；仿真为 simId） */
  deviceId: string;
  /** 归一化硬件 MAC（AA:BB:CC:DD:EE:FF） */
  mac?: string | null;
  /** 蓝牙广播名称 */
  name?: string | null;
  /** 信号强度 dBm */
  rssi: number;
  /** 设备协议类型（jw / cv / cm） */
  vendor: WSVendor;
  /** 设备形态类型（watch / band / screenlessBand / ring / glasses / unknown） */
  deviceType: WSDeviceType;
  /** 广播识别出的主控芯片平台（如有） */
  mcuPlatform?: WSMcuPlatform | null;
  /** 广播携带的外观颜色与尺寸信息（如戒指圈号） */
  appearance?: WSDeviceAppearance | null;
  /** 是否为系统已连接/已配对找回设备 */
  isSystemPaired?: boolean;
  /** 是否为 Simulation 虚拟设备 */
  isSimulated?: boolean;
  /** 原始厂商广播字节 */
  manufacturerData?: Uint8Array | null;
}

/** 创建或恢复单设备会话的双键寻址描述符（mac 与 deviceId 至少传其一） */
export interface WSSessionTarget {
  /** 业务持久化唯一物理地址（AA:BB:CC:DD:EE:FF） */
  mac?: string | null;
  /** 平台蓝牙连接句柄（Android 为 MAC；iOS/小程序为外设 UUID） */
  deviceId?: string | null;
  /** 已知设备协议类型（jw / cv / cm） */
  vendor?: WSVendor | null;
  /** 已知设备形态类型（watch / band / screenlessBand / ring / glasses） */
  deviceType?: WSDeviceType | null;
  /** 缓存的设备显示名称 */
  name?: string | null;
}

/** autoReconnect 模式下的指数退避重连策略 */
export interface WSReconnectPolicy {
  /** 首次重连等待毫秒数 */
  initialDelayMs?: number;
  /** 退避最大间隔毫秒数 */
  maxDelayMs?: number;
  /** 指数退避乘数 */
  backoffMultiplier?: number;
  /** 最大重连次数；默认 8 次，显式传 null 表示持续托管重连直至主动 disconnect、cancelConnect 或 unbind */
  maxAttempts?: number | null;
}

/** 发起会话连接配置 */
export interface WSConnectOptions {
  /** 当前登录业务用户唯一 ID（用于 JW 登录/绑定及四端数据库/同步游标隔离） */
  userId: string;
  /** 可选设备连接密码（部分 CV 协议设备鉴权使用，不传默认 "0000"） */
  password?: string | null;
  /** 单次物理连接与 GATT 服务准备超时毫秒数 */
  connectTimeoutMs?: number;
  /** 单次连接或常驻托管自动回连 */
  mode?: WSConnectMode;
  /** 自定义自动回连退避参数 */
  reconnectPolicy?: WSReconnectPolicy | null;
  /** 连接前预置的设备能力列表（可选；传入后连上即生效，优先于设备默认/内置能力） */
  capabilitiesOverride?: WSDeviceCapabilities | null;
}

/** 鉴权执行结果 */
export interface WSAuthResult {
  /** 是否已完成鉴权并进入 ready 状态 */
  isReady: boolean;
  /** 本次是否执行了首次新设备绑定 */
  isFirstBind: boolean;
  /** 完成后的当前会话阶段 */
  phase: WSSessionPhase;
  /** 当 isReady == false（phase == authRejected）时，指示上层需引导用户执行的交互动作 */
  requiredAction?: WSAuthAction;
}

/** 高危不可逆操作显式确认参数 */
export interface WSConfirmOptions {
  /** 必须显式为 true，否则抛 CONFIRMATION_REQUIRED */
  confirmed: boolean;
}

/** 归一化设备基础硬件与固件信息 */
export interface WSDeviceInfo {
  /** 设备蓝牙名称 */
  name?: string | null;
  /** 真实硬件 MAC 地址 */
  mac?: string | null;
  /** 当前平台连接句柄 */
  deviceId: string;
  /** 设备协议类型（jw / cv / cm） */
  vendor: WSVendor;
  /** 设备形态类型（watch / band / screenlessBand / ring / glasses / unknown） */
  deviceType: WSDeviceType;
  /** 机型编码或固件型号标识 */
  modelId?: string | null;
  /** 固件版本号 */
  firmwareVersion?: string | null;
  /** 硬件版本号 */
  hardwareVersion?: string | null;
  /** 设备序列号 SN */
  serialNumber?: string | null;
  /** 主控芯片平台 */
  mcuPlatform?: WSMcuPlatform | null;
  /** 可选外观颜色与尺寸属性 */
  appearance?: WSDeviceAppearance | null;
}

/** 设备电池电量与充电状态 */
export interface WSBatteryInfo {
  /** 电量百分比 0..100 */
  percent: number;
  /** 充电状态 */
  chargingState: WSChargingState;
  /** 可选电池毫伏电压 */
  voltageMv?: number | null;
  /** 读取或推送更新时间戳 */
  updatedAtMs: number;
}

/** 单项功能的读写能力描述（区分是否支持该功能、是否可从设备回读、是否可下发设置） */
export interface WSFeatureAccess {
  /** 是否支持该功能（决定 UI 是否展示入口） */
  enabled?: boolean;
  /** 是否支持从设备回读当前配置（false 表示仅本地缓存或不可回读，不应发读指令避免超时） */
  read?: boolean;
  /** 是否支持下发设置到设备 */
  write?: boolean;
}

/** 单个健康指标的子能力描述（enabled/measure/privateMode 为布尔值，autoMeasure/highAlert/lowAlert 为 WSFeatureAccess） */
export interface WSHealthMetricCapability {
  /** 是否支持该健康指标（展示 / 历史同步） */
  enabled?: boolean;
  /** 是否支持手动单次测量 */
  measure?: boolean;
  /** 定时自动监测读写能力 */
  autoMeasure: WSFeatureAccess;
  /** 过高预警读写能力 */
  highAlert: WSFeatureAccess;
  /** 过低预警读写能力 */
  lowAlert: WSFeatureAccess;
  /** 是否支持私人模式 / 校准 */
  privateMode?: boolean;
}

/** 设备支持的功能能力列表（挂载于 session.capabilities，由 readCapabilities 返回，并支持连接前/连接后覆写） */
export interface WSDeviceCapabilities {
  /** 心率能力 */
  heartRate: WSHealthMetricCapability;
  /** 血氧能力 */
  spO2: WSHealthMetricCapability;
  /** 血压能力 */
  bloodPressure: WSHealthMetricCapability;
  /** 体温能力 */
  temperature: WSHealthMetricCapability;
  /** 压力能力 */
  pressure: WSHealthMetricCapability;
  /** 心率变异性 (HRV) 能力 */
  hrv: WSHealthMetricCapability;
  /** 血糖能力 */
  bloodGlucose: WSHealthMetricCapability;
  /** 心电图 (ECG) 能力 */
  ecg: WSHealthMetricCapability;
  /** 尿酸能力 */
  uricAcid: WSHealthMetricCapability;
  /** 血脂能力 */
  bloodFat: WSHealthMetricCapability;
  /** 步数 */
  step?: boolean;
  /** 睡眠 */
  sleep?: boolean;
  /** 全天连续心率开关 */
  allDayHeartRate?: boolean;
  /** 设备端运动模式 */
  sport?: boolean;
  /** App 发起并控制设备运动（开始/暂停/继续/结束） */
  controlDeviceSport?: boolean;
  /** 多语言设置读写能力 */
  language: WSFeatureAccess;
  /** 12/24 小时制读写能力 */
  displayFormat: WSFeatureAccess;
  /** 公英制与温度单位读写能力 */
  units: WSFeatureAccess;
  /** 转腕亮屏读写能力 */
  raiseToWake: WSFeatureAccess;
  /** 免打扰读写能力 */
  doNotDisturb: WSFeatureAccess;
  /** 亮屏时长读写能力 */
  screenDuration: WSFeatureAccess;
  /** 亮度调节读写能力 */
  brightness: WSFeatureAccess;
  /** 久坐提醒读写能力 */
  sedentaryReminder: WSFeatureAccess;
  /** 喝水提醒读写能力 */
  drinkWaterReminder: WSFeatureAccess;
  /** 闹钟管理读写能力 */
  alarm: WSFeatureAccess;
  /** 最大支持闹钟条数 */
  maxAlarms?: number;
  /** 女性生理周期读写能力 */
  femaleHealth: WSFeatureAccess;
  /** 恢复出厂 / 重置设备 */
  reset?: boolean;
  /** 消息通知推送 */
  notifications?: boolean;
  /** 查找设备 */
  findDevice?: boolean;
  /** 遥控拍照 */
  camera?: boolean;
  /** 天气预报推送 */
  weather?: boolean;
  /** 音乐控制 */
  musicControl?: boolean;
  /** 表盘切换与自定义表盘 */
  watchFace?: boolean;
  /** 常用联系人同步 */
  contacts?: boolean;
  /** 最大支持联系人条数 */
  maxContacts?: number;
  /** SOS 紧急联系人 */
  sosContacts?: boolean;
  /** 最大支持 SOS 联系人条数 */
  maxSosContacts?: number;
  /** 蓝牙通话音频 / 耳机 */
  btCallAudio?: boolean;
  /** 电子卡包 */
  electronicCard?: boolean;
  /** 佩戴检测读写能力 */
  wearDetection: WSFeatureAccess;
  /** 马达震动强度调节 */
  vibrationLevel?: boolean;
  /** 指示灯控制 */
  indicatorLight?: boolean;
  /** 触控远控读写能力 */
  touchRemoteControl: WSFeatureAccess;
  /** 端侧录音 */
  voiceRecording?: boolean;
}

/** 单设备会话不可变状态快照 */
export interface WSSessionState {
  /** 会话稳定主键（优先为归一化 mac） */
  sessionKey: string;
  /** 当前生命周期阶段 */
  phase: WSSessionPhase;
  /** 当前连接托管模式 */
  connectMode: WSConnectMode;
  /** 当前连续自动重连尝试次数 */
  reconnectAttempt?: number;
  /** 设备协议类型 */
  vendor?: WSVendor | null;
  /** 设备形态类型 */
  deviceType?: WSDeviceType;
  /** 当前已鉴权绑定的业务 userId */
  authenticatedUserId?: string | null;
  /** 设备完整信息快照 */
  deviceInfo?: WSDeviceInfo | null;
  /** 设备支持的功能能力列表 */
  capabilities?: WSDeviceCapabilities | null;
  /** 最新电量快照 */
  battery?: WSBatteryInfo | null;
  /** 实时佩戴状态（null 表示设备不支持或未知） */
  isWearing?: boolean | null;
  /** 最近一次读取或更新的连接信号强度 dBm */
  rssi?: number | null;
  /** 当前是否正在同步历史健康数据 */
  isSyncingHealth?: boolean;
  /** 最近一次失败或异常断链错误 */
  lastError?: WSError | null;
  /** 当 phase == authRejected 时，指示上层需引导用户执行的交互动作（confirmForceBind / inputPassword / confirmOnDevice） */
  requiredAuthAction?: WSAuthAction;
}

/** 顶层会话池列表中单条会话的摘要视图 */
export interface WSSessionSnapshot {
  /** 会话稳定主键 */
  sessionKey: string;
  /** 硬件 MAC */
  mac?: string | null;
  /** 当前平台连接句柄 */
  deviceId: string;
  /** 设备协议类型 */
  vendor?: WSVendor | null;
  /** 设备形态类型 */
  deviceType: WSDeviceType;
  /** 会话当前完整状态 */
  state: WSSessionState;
  /** 是否正在执行 closeSession 清理释放 */
  isClosing?: boolean;
}

/** 写设置与控制指令的执行确认回执 */
export interface WSOperationReceipt {
  /** 实际达成的确认等级（written / acked / replied / verified） */
  level: WSConfirmationLevel;
  /** 确认完成毫秒时间戳 */
  timestampMs: number;
}

/** 多设备群发执行结果汇总报告（单台失败不中断其余设备） */
export interface WSBroadcastReport {
  /** 成功下发的 sessionKey -> 确认回执 */
  succeeded: Record<string, WSOperationReceipt>;
  /** 因未 ready 或不支持该能力而自动跳过的 sessionKey -> 原因 */
  skipped: Record<string, WSBroadcastSkipReason>;
  /** 下发失败的 sessionKey -> 错误详情 */
  failed: Record<string, WSError>;
}

/** 时间与时区同步参数（不传时 SDK 自动取宿主系统当前时间与本地时区偏移） */
export interface WSTimeSyncParams {
  /** UTC Unix 秒级时间戳 */
  unixSeconds: number;
  /** 相对 UTC 的时区偏移分钟数（如东八区为 +480） */
  tzOffsetMinutes: number;
}

/** 设备基础展示制式 */
export interface WSDisplayFormat {
  /** true 为公制 (km/kg)，false 为英制 (mile/lb) */
  isMetric: boolean;
  /** true 为 24 小时制，false 为 12 小时制 */
  is24Hour: boolean;
  /** 可选日期展示格式 */
  dateFormat?: WSDateFormat | null;
}

/** 各专项健康指标设备端展示单位（不影响入库与 SDK 返回记录的国际标准基准单位） */
export interface WSMeasurementUnits {
  /** 体温显示单位 */
  temperature?: WSTemperatureUnit;
  /** 血糖显示单位 */
  bloodGlucose?: WSBloodGlucoseUnit;
  /** 血压显示单位 */
  bloodPressure?: WSBloodPressureUnit;
  /** 尿酸显示单位 */
  uricAcid?: WSUricAcidUnit;
  /** 血脂显示单位 */
  bloodLipid?: WSBloodLipidUnit;
}

/** 用户生理档案（用于设备侧步幅、运动消耗及基础代谢估算） */
export interface WSUserProfile {
  /** 生理性别 */
  gender: WSGender;
  /** 出生年份（如 1995） */
  birthYear: number;
  /** 出生月份 1..12 */
  birthMonth: number;
  /** 出生日 1..31 */
  birthDay?: number;
  /** 身高（厘米 cm） */
  heightCm: number;
  /** 体重（千克 kg） */
  weightKg: number;
  /** 步长（厘米 cm，可选；未传时由设备或驱动按身高估算） */
  stepLengthCm?: number | null;
}

/** 每日活动目标配置 */
export interface WSActivityGoals {
  /** 目标步数 */
  steps: number;
  /** 目标活动消耗千卡 (kcal) */
  caloriesKcal?: number | null;
  /** 目标距离（米 m） */
  distanceMeters?: number | null;
  /** 目标中高强度锻炼分钟数 */
  durationMinutes?: number | null;
}

/** 女性生理周期与手环提醒配置 */
export interface WSFemaleHealthConfig {
  /** 是否开启女性健康周期追踪 */
  enabled: boolean;
  /** 生理周期总天数（通常 21..45） */
  cycleDays: number;
  /** 经期持续天数（通常 2..10） */
  periodDays: number;
  /** 最近一次经期开始日当天零点时间戳 */
  lastPeriodStartUnixSec: number;
  /** 是否开启手环提醒 */
  reminderEnabled?: boolean;
  /** 提前提醒天数 */
  advanceDays?: number;
  /** 提醒小时 0..23 */
  reminderHour?: number;
  /** 提醒分钟 0..59 */
  reminderMinute?: number;
}

/** 通用时间窗开关配置（适用于抬腕亮屏、勿扰模式等） */
export interface WSTimeWindowConfig {
  /** 总开关 */
  enabled: boolean;
  /** 是否全天生效（true 时忽略起止时分或自动映射为 00:00-23:59） */
  allDay?: boolean;
  /** 开始小时 0..23 */
  startHour?: number;
  /** 开始分钟 0..59 */
  startMinute?: number;
  /** 结束小时 0..23 */
  endHour?: number;
  /** 结束分钟 0..59 */
  endMinute?: number;
}

/** 周期性间隔提醒配置（久坐、饮水、洗手、吃药） */
export interface WSIntervalReminderConfig {
  /** 提醒类型 */
  type: WSReminderType;
  /** 开关 */
  enabled: boolean;
  /** 提醒间隔分钟数（如 30 / 60） */
  intervalMinutes: number;
  /** 每日生效开始小时 0..23 */
  startHour?: number;
  /** 每日生效开始分钟 0..59 */
  startMinute?: number;
  /** 每日生效结束小时 0..23 */
  endHour?: number;
  /** 每日生效结束分钟 0..59 */
  endMinute?: number;
  /** 午休时段（12:00-14:00）是否免打扰 */
  noonBreakDnd?: boolean;
  /** 星期重复位掩码（bit0=周日 .. bit6=周六，0x7F=每天，0=单次） */
  repeatDaysMask?: number;
}

/** 单条设备闹钟实体 */
export interface WSAlarm {
  /** 闹钟槽位 ID（0..maxCapacity-1） */
  id: number;
  /** 闹钟启用状态 */
  enabled: boolean;
  /** 小时 0..23 */
  hour: number;
  /** 分钟 0..59 */
  minute: number;
  /** 星期重复位掩码（bit0=周日 .. bit6=周六，0 表示仅响一次） */
  repeatDaysMask: number;
  /** 可选闹钟标签文本（支持标签的协议自动截断写入） */
  label?: string | null;
}

/** 设备闹钟列表与容量 */
export interface WSAlarmList {
  /** 该设备允许创建的最大闹钟条数 */
  maxCapacity: number;
  /** 当前已配置的闹钟列表 */
  items: WSAlarm[];
}

/** 通讯录或紧急 SOS 联系人条目 */
export interface WSContact {
  /** 联系人姓名 */
  name: string;
  /** 电话号码 */
  phone: string;
}

/** 联系人查询结果与容量 */
export interface WSContactList {
  /** 该设备支持的最大联系人条数 */
  maxCapacity: number;
  /** 当前联系人列表 */
  items: WSContact[];
}

/** 设备当前手动测量可用状态 */
export interface WSMeasureStatus {
  /** 设备当前是否正在进行其他测量或运动 */
  isBusy: boolean;
  /** 佩戴检测状态（null 表示固件不支持预检） */
  isWearing?: boolean | null;
  /** 当前正在测量的指标类型 */
  activeMetric?: WSMetricType | null;
}

/** 生理指标自动监测配置与能力自描述（读取接口返回，UI 据此直接决定开关/间隔/时间段显隐与可选项） */
export interface WSAutoMeasureConfig {
  /** 指标类型 */
  metric: WSMetricType;
  /** 当前设备是否支持该项自动监测（false 时 UI 直接隐藏入口） */
  supported?: boolean;
  /** 当前自动监测开关状态 */
  enabled: boolean;
  /** 当前设备固件是否支持修改监测间隔（false 时 UI 隐藏间隔设置） */
  canModifyInterval?: boolean;
  /** 当前自动监测间隔分钟数（设备无间隔概念时为 null） */
  intervalMinutes?: number | null;
  /** 设备允许选择的监测间隔列表（分钟，如 [5, 10, 15, 30, 60]；不可修改时为空列表） */
  supportedIntervals: number[];
  /** 当前设备固件是否支持修改生效时间窗（仅少数无屏表等机型为 true） */
  canModifyWindow?: boolean;
  /** 当前生效起始分钟（0..1439；不支持时间窗时为 null） */
  startMinute?: number | null;
  /** 当前生效结束分钟（0..1439；不支持时间窗时为 null） */
  endMinute?: number | null;
  /** 设备允许设置的最早起始分钟（0..1439） */
  minStartMinute?: number | null;
  /** 设备允许设置的最晚结束分钟（0..1439） */
  maxEndMinute?: number | null;
}

/** 设置生理指标自动监测入参（enabled 必填，其余高级参数均可选；设备不支持时 SDK 自动安全降级忽略） */
export interface WSAutoMeasureParams {
  /** 自动监测开关 */
  enabled: boolean;
  /** 可选监测间隔分钟数（仅 canModifyInterval==true 时生效；不传沿用设备当前或默认间隔） */
  intervalMinutes?: number | null;
  /** 可选生效起始分钟 0..1439（仅 canModifyWindow==true 时生效） */
  startMinute?: number | null;
  /** 可选生效结束分钟 0..1439（仅 canModifyWindow==true 时生效） */
  endMinute?: number | null;
}

/** 心率异常预警配置（含高低预警能力自描述） */
export interface WSHeartRateAlertConfig {
  /** 高心率预警开关 */
  highEnabled?: boolean;
  /** 高心率预警阈值（bpm） */
  highBpm?: number | null;
  /** 低心率预警开关 */
  lowEnabled?: boolean;
  /** 低心率预警阈值（bpm） */
  lowBpm?: number | null;
  /** 设备是否支持高心率预警（UI 自描述） */
  supportsHigh?: boolean;
  /** 设备是否支持低心率预警（UI 自描述） */
  supportsLow?: boolean;
}

/** 低血氧预警配置 */
export interface WSSpO2AlertConfig {
  /** 低血氧预警开关 */
  enabled?: boolean;
  /** 低血氧预警阈值（%，如 90） */
  lowPercent?: number | null;
  /** 设备是否支持自定义阈值（false 时仅开关） */
  supportsThreshold?: boolean;
}

/** 高温预警配置 */
export interface WSTemperatureAlertConfig {
  /** 高温预警开关 */
  enabled?: boolean;
  /** 高温预警阈值（°C） */
  highCelsius?: number | null;
}

/** 血压异常预警配置 */
export interface WSBloodPressureAlertConfig {
  /** 血压异常预警开关 */
  enabled?: boolean;
  /** 收缩压上限（mmHg） */
  highSystolicMmHg?: number | null;
  /** 舒张压上限（mmHg） */
  highDiastolicMmHg?: number | null;
  /** 收缩压下限（mmHg） */
  lowSystolicMmHg?: number | null;
  /** 舒张压下限（mmHg） */
  lowDiastolicMmHg?: number | null;
}

/** 私人血压校准参数 */
export interface WSBpCalibration {
  /** 是否启用私人血压基准 */
  enabled: boolean;
  /** 基准收缩压 (mmHg) */
  systolicMmHg: number;
  /** 基准舒张压 (mmHg) */
  diastolicMmHg: number;
}

/** 私人血糖校准参数（国际基准单位 mmol/L） */
export interface WSBgCalibration {
  /** 是否启用私人血糖基准 */
  enabled: boolean;
  /** 空腹血糖基准值 (mmol/L) */
  fastingMmolL: number;
  /** 可选餐后 2 小时血糖基准值 (mmol/L) */
  postMealMmolL?: number | null;
}

/** 私人尿酸校准参数（国际基准单位 μmol/L） */
export interface WSUricAcidCalibration {
  /** 是否启用私人尿酸基准 */
  enabled: boolean;
  /** 基准尿酸值 (μmol/L，常见范围 80..600) */
  uricAcidUmolL: number;
}

/** 私人血脂校准参数（国际基准单位 mmol/L） */
export interface WSBloodLipidCalibration {
  /** 是否启用私人血脂基准 */
  enabled: boolean;
  /** 总胆固醇基准值 (mmol/L) */
  totalCholesterolMmolL: number;
  /** 可选甘油三酯基准值 (mmol/L) */
  triglyceridesMmolL?: number | null;
}

/** 设备端当前运动会话状态（用于查询与断连恢复） */
export interface WSSportSessionState {
  /** 运行状态（idle / running / paused / ended） */
  runState: WSSportRunState;
  /** 当前运动类型（非 idle 时存在） */
  sportType?: WSSportType | null;
  /** 运动开始时间戳 */
  startUnixSec?: number | null;
  /** 累计有效运动秒数 */
  activeDurationSec?: number;
}

/** 设备运动进行中的实时指标快照 */
export interface WSSportRealtimeData {
  /** 运动类型 */
  sportType: WSSportType;
  /** 当前运行态 */
  runState: WSSportRunState;
  /** 已持续运动秒数 */
  durationSec: number;
  /** 实时心率 bpm */
  heartRateBpm?: number | null;
  /** 运动步数 */
  steps?: number | null;
  /** 运动距离（米 m） */
  distanceMeters?: number | null;
  /** 消耗热量 (kcal) */
  caloriesKcal?: number | null;
  /** 实时配速（秒/公里） */
  paceSecPerKm?: number | null;
  /** 实时步频（步/分钟） */
  cadenceSpm?: number | null;
}

/** 手机辅助定位下发给手环的实时距离与配速参数 */
export interface WSGpsPoint {
  /** 纬度 */
  latitude: number;
  /** 经度 */
  longitude: number;
  /** 本次运动累计 GPS 距离（米 m） */
  totalDistanceMeters: number;
  /** 当前配速（秒/公里） */
  paceSecPerKm?: number | null;
  /** 当前速度 (m/s) */
  speedMps?: number | null;
  /** 采样秒时间戳 */
  timestampSec: number;
}

/** 运动实时数据更新事件 */
export interface WSSportRealtimeUpdatedEvent {
  /** 实时指标数据 */
  data: WSSportRealtimeData;
}

/** 设备端或手机端引起的运动状态变更事件 */
export interface WSSportStateChangedEvent {
  /** 变更后的最新运动状态 */
  state: WSSportSessionState;
}

/** 消息通知总开关与各应用通道启用集合 */
export interface WSNotificationConfig {
  /** 消息提醒总开关 */
  masterEnabled: boolean;
  /** 已开启通知的应用通道集合 */
  enabledChannels: ReadonlySet<WSAppChannel> | WSAppChannel[];
}

/** 推送给手环的来电信息 */
export interface WSIncomingCall {
  /** 来电联系人姓名 */
  callerName?: string | null;
  /** 来电号码 */
  phoneNumber: string;
}

/** 推送给手环的应用通知内容（SDK 内部按 UTF-8 字符边界自动安全截断） */
export interface WSAppMessage {
  /** 可选消息 ID（用于后续撤回/删除单条通知） */
  messageId?: number | null;
  /** 所属应用类型 */
  channel: WSAppChannel;
  /** 通知标题或发送人 */
  title: string;
  /** 通知正文 */
  body: string;
  /** 消息产生时间戳 */
  timestampSec?: number | null;
}

/** 同步至手环显示的当前手机媒体播放状态 */
export interface WSMusicState {
  /** 播放状态 */
  playState: WSMusicPlayState;
  /** 歌曲标题 */
  title?: string | null;
  /** 歌手名称 */
  artist?: string | null;
  /** 归一化音量百分比 0..100（内部自动换算如 JW 的 0..63） */
  volumePercent?: number;
}

/** 单日天气预报条目 */
export interface WSWeatherForecastDay {
  /** 预报日期零点时间戳 */
  dateUnixSec: number;
  /** 天气状况编码 */
  code: WSWeatherCode;
  /** 最低气温 (°C) */
  minCelsius: number;
  /** 最高气温 (°C) */
  maxCelsius: number;
}

/** 完整实时天气与多日预报推送载荷（统一摄氏度输入，手环按自身温度单位显示） */
export interface WSWeatherPayload {
  /** 城市名称 */
  cityName: string;
  /** 当前天气编码 */
  currentCode: WSWeatherCode;
  /** 当前实时气温 (°C) */
  currentCelsius: number;
  /** 今日最低气温 (°C) */
  minCelsius: number;
  /** 今日最高气温 (°C) */
  maxCelsius: number;
  /** 可选空气质量指数 AQI */
  aqi?: number | null;
  /** 可选紫外线指数 0..15 */
  uvIndex?: number | null;
  /** 可选相对湿度百分比 0..100 */
  humidityPercent?: number | null;
  /** 未来多日天气预报列表 */
  forecastDays: WSWeatherForecastDay[];
}

/** 手环摇一摇或点击快门触发手机拍照事件 */
export interface WSCameraShutterEvent {
  /** 触发毫秒时间戳 */
  timestampMs: number;
}

/** 手环端主动退出遥控拍照界面事件 */
export interface WSCameraExitedEvent {
  /** 退出毫秒时间戳 */
  timestampMs: number;
}

/** 手环发起或停止查找手机响铃事件 */
export interface WSFindPhoneEvent {
  /** true 为开始查找响铃，false 为手环侧取消查找 */
  started: boolean;
}

/** 手环侧点击接听/拒接/静音来电事件 */
export interface WSCallActionEvent {
  /** 来电操作类型 */
  action: WSCallAction;
}

/** 手环侧触发音乐播放控制事件 */
export interface WSMusicActionEvent {
  /** 音乐控制动作 */
  action: WSMusicAction;
}

/** 手环主动请求手机刷新下发最新天气事件 */
export interface WSWeatherRefreshRequestedEvent {
  /** 请求时间戳 */
  timestampMs: number;
}

/** 顶层聚合多设备主动交互事件的包装结构（附带触发设备会话主键） */
export interface WSDeviceInteractEnvelope {
  /** 触发该事件的设备会话唯一键 */
  sessionKey: string;
  /** 触发设备 MAC */
  mac?: string | null;
  /** 触发设备协议类型 */
  vendor?: WSVendor | null;
  /** 触发设备形态类型（如 watch / ring / glasses） */
  deviceType: WSDeviceType;
  /** 具体交互事件载荷 */
  event: WSInteractEvent;
}

/** 设备表盘当前状态（一期支持内置表盘查询与切换） */
export interface WSWatchFaceState {
  /** 当前正在使用的表盘索引（从 0 开始） */
  activeSlotIndex: number;
  /** 内置表盘槽位总数 */
  builtInCount: number;
  /** 是否支持自定义表盘下发 */
  supportsCustomFace?: boolean;
}

/** 二期自定义/市场表盘下发载荷契约 */
export interface WSCustomWatchFacePayload {
  /** 表盘资源 ID */
  faceId?: string | null;
  /** 编译或打包后的表盘二进制流 */
  binaryData: Uint8Array;
  /** 目标写入槽位 */
  slotIndex?: number | null;
}

/** 二期统一芯片级固件升级配置契约 */
export interface WSOtaOptions {
  /** 目标固件版本号 */
  expectedVersion?: string | null;
  /** 传输前校验镜像完整性 */
  verifyCrc?: boolean;
}

/** 大文件传输（OTA / 表盘 / 长同步）通用进度结构 */
export interface WSTransferProgress {
  /** 0..100 整数进度百分比 */
  percent: number;
  /** 已传输字节数 */
  transferredBytes?: number | null;
  /** 总字节数 */
  totalBytes?: number | null;
}

/** 戒指/无屏手环/智能眼镜 LED 状态指示灯配置 */
export interface WSIndicatorLightConfig {
  /** 指示灯总开关 */
  enabled: boolean;
  /** 灯效模式 */
  effect?: WSLightEffect;
  /** 可选亮度百分比 0..100 */
  brightnessPercent?: number | null;
  /** 可选闪烁次数 */
  flashCount?: number | null;
  /** 可选持续秒数 */
  durationSec?: number | null;
}

/** 戒指/智能眼镜触控或敲击隔空远控手机配置 */
export interface WSTouchRemoteConfig {
  /** 远程控制总开关 */
  enabled: boolean;
  /** 受控目标场景（camera / shortVideo / mediaPlayer / ebook / slides） */
  target: WSRemoteControlTarget;
  /** 物理触发方式（touch 触控 / tap 敲击） */
  controlMode?: WSTouchControlMode | null;
  /** 可选宿主手机屏幕像素宽度（用于 HID 滑动坐标校准） */
  screenWidthPx?: number | null;
  /** 可选宿主手机屏幕像素高度 */
  screenHeightPx?: number | null;
  /** 阅读器翻页方向偏好 */
  ebookDirection?: WSEbookPageDirection | null;
}

/** 设备出厂激活状态信息 */
export interface WSActivationInfo {
  /** 当前激活阶段 */
  state: WSActivationState;
  /** 激活时间戳（未激活时为 null） */
  activatedAtSec?: number | null;
}

/** 设备端第三方健康算法授权信息（如 GoMore EUID 与授权状态） */
export interface WSAlgorithmLicenseInfo {
  /** 设备是否支持该算法授权模块 */
  supported: boolean;
  /** 授权版本档位（如 0=标准版, 1=轻量版） */
  licenseTier?: number | null;
  /** 设备侧是否已写入有效授权 Key */
  isKeySaved?: boolean;
  /** 设备芯片唯一授权识别码 EUID（用于向云端换取 Key） */
  euid?: string | null;
  /** 算法库版本号 */
  algorithmVersion?: string | null;
}

/** 带麦穿戴设备（AI 戒指 / 智能眼镜）端侧录音状态 */
export interface WSRecordingStatus {
  /** 录音状态（idle / recording / paused） */
  state: WSRecordingState;
  /** 当前会话已录秒数 */
  durationSec?: number;
  /** 本次录音开始时间戳 */
  startTimestampSec?: number | null;
}

/** 端侧单次录音时长限制配置 */
export interface WSRecordingConfig {
  /** 是否启用单次最长录音限制 */
  limitEnabled: boolean;
  /** 单次最大录音分钟数 */
  maxDurationMinutes: number;
}

/** 设备端侧录音闪存（NAND Flash）格式与容量信息 */
export interface WSRecordingStorageInfo {
  /** 录音编码格式（opus / mp3 / wav / pcm） */
  format: WSAudioFormat;
  /** 采样率 Hz（如 8000 / 16000 / 32000 / 44100） */
  sampleRateHz: number;
  /** 比特率 kbps（如 16 / 32 / 64 / 128） */
  bitrateKbps: number;
  /** 声道数（1=单声道, 2=立体声） */
  channels?: number;
  /** 当前已存储录音文件总数 */
  fileCount: number;
  /** 总存储字节数 */
  totalBytes: number;
  /** 已使用存储字节数 */
  usedBytes: number;
}

/** 端侧存储的单个录音文件元数据 */
export interface WSAudioFileEntry {
  /** 设备内文件名 */
  fileName: string;
  /** 可选文件字节大小 */
  sizeBytes?: number | null;
  /** 可选创建时间戳 */
  createdAtSec?: number | null;
}

/** 从设备端完整下载并校验通过后的录音文件载荷 */
export interface WSAudioFileData {
  /** 文件名 */
  fileName: string;
  /** 音频编码格式 */
  format: WSAudioFormat;
  /** 完整音频二进制字节流 */
  data: Uint8Array;
}

/** 端侧录音实时翻译投屏配置（适用于带屏戒指/手环/AI 智能眼镜提词） */
export interface WSRealtimeTranslationConfig {
  /** 实时翻译开关 */
  enabled: boolean;
  /** 设备单屏可显示最大字符数 */
  maxScreenChars?: number | null;
}

/** 实时语音音频流分片事件 */
export interface WSAudioStreamChunkEvent {
  /** 音频编码格式 */
  format: WSAudioFormat;
  /** 实时推送的音频帧字节 */
  chunk: Uint8Array;
  /** 接收毫秒时间戳 */
  timestampMs: number;
}

/** 设备侧主动触发录音开始/暂停/结束状态变更事件 */
export interface WSAudioStateChangedEvent {
  /** 最新录音状态 */
  status: WSRecordingStatus;
}

/** 私人健康校准参数判别联合类型 */
export type WSCalibrationConfig = (WSBpCalibration & { readonly kind: "bloodPressure" }) | (WSBgCalibration & { readonly kind: "bloodGlucose" }) | (WSUricAcidCalibration & { readonly kind: "uricAcid" }) | (WSBloodLipidCalibration & { readonly kind: "bloodLipid" });

/** 设备运动实时状态与指标事件流判别联合类型 */
export type WSSportEvent = (WSSportRealtimeUpdatedEvent & { readonly kind: "realtimeUpdated" }) | (WSSportStateChangedEvent & { readonly kind: "stateChanged" });

/** 设备主动发起的手机联动交互事件判别联合类型 */
export type WSInteractEvent = (WSCameraShutterEvent & { readonly kind: "cameraShutter" }) | (WSCameraExitedEvent & { readonly kind: "cameraExited" }) | (WSFindPhoneEvent & { readonly kind: "findPhone" }) | (WSCallActionEvent & { readonly kind: "callAction" }) | (WSMusicActionEvent & { readonly kind: "musicAction" }) | (WSWeatherRefreshRequestedEvent & { readonly kind: "weatherRefreshRequested" });

/** 端侧录音状态变更与实时语音流事件联合类型 */
export type WSAudioEvent = (WSAudioStreamChunkEvent & { readonly kind: "streamChunk" }) | (WSAudioStateChangedEvent & { readonly kind: "stateChanged" });

/** 设备当日实时累计活动概览（均采用国际标准单位） */
export interface WSTodaySummary {
  /** 今日累计总步数 */
  steps: number;
  /** 今日累计总距离（米 m） */
  distanceMeters: number;
  /** 今日累计活动消耗热量 (kcal) */
  caloriesKcal: number;
  /** 今日锻炼/活跃分钟数 */
  activeMinutes?: number | null;
  /** 读取时间戳 */
  queriedAtSec: number;
}

/** 分时段历史步数/活动记录（对应 ws_step_records 表） */
export interface WSStepRecord {
  /** 所属业务用户 ID */
  userId: string;
  /** 源设备归一化 MAC */
  deviceMac: string;
  /** 时间片起始 Unix 秒 */
  bucketStartSec: number;
  /** 时间片跨度秒数（如 900=15分钟, 1800=30分钟, 3600=1小时） */
  bucketDurationSec: number;
  /** 该时间片步数 */
  steps: number;
  /** 该时间片热量 (kcal) */
  caloriesKcal: number;
  /** 该时间片距离 (m) */
  distanceMeters: number;
  /** 来源设备协议类型（jw / cv / cm） */
  sourceVendor: WSVendor;
}

/** JW 协议离散睡眠状态跳变点（仅微信小程序/uni-app 等无内置 SQLite 端同步 JW 设备时在 WSHistoryBundle.sleepPoints 中对外产出，交由后端合并计算完整睡眠；Android/iOS/Flutter 在内部存入 ws_jw_sleep_points 并自动聚合为完整 WSSleepSession） */
export interface WSSleepPoint {
  /** 所属业务用户 ID */
  userId: string;
  /** 源设备归一化 MAC */
  deviceMac: string;
  /** 状态切换时刻 Unix 秒（由设备本地自然日 00:00 + minutes * 60 计算，自动进位 minutes=1440 跨零点） */
  timestampSec: number;
  /** 睡眠状态模式（light=1 / deep=2 / awake=3 / rem=4） */
  mode: WSSleepPointMode;
}

/** 离散睡眠状态点（WSSleepPoint）聚合为完整睡眠会话（WSSleepSession）的切分规则参数 */
export interface WSSleepAggregationOptions {
  /** 判定退出当前睡眠段的清醒间隔阈值（分钟）：遇到 awake(0x03) 且距下一非清醒睡眠点 >= 该阈值时结束本段并切分新会话（隔离夜间主睡与白天午睡） */
  wakeSplitMinutes?: number;
  /** 单段有效睡眠最小时长门槛（deep + light + rem 分钟数），过滤桌面静置误判并保留正常午睡 */
  minSessionMinutes?: number;
}

/** 单段睡眠分期明细 */
export interface WSSleepStageSegment {
  /** 分期类型（awake / light / deep / rem） */
  stage: WSSleepStageType;
  /** 分段开始 Unix 秒 */
  startSec: number;
  /** 分段结束 Unix 秒 */
  endSec: number;
}

/** 完整单次睡眠会话记录（对应 ws_sleep_sessions 表；同一归属日 date 下可存在 1..N 段以覆盖夜间主睡与午间小睡。Android/iOS/Flutter 对 CM/CV/JW 设备统一产出本模型；小程序仅在 CV/CM 设备下产出本模型，JW 设备产出 WSSleepPoint） */
export interface WSSleepSession {
  /** 所属业务用户 ID */
  userId: string;
  /** 源设备归一化 MAC */
  deviceMac: string;
  /** 睡眠归属本地自然日（YYYY-MM-DD，以醒来时间 sleepEndSec 所在本地日期为准） */
  date: string;
  /** 入睡 Unix 秒 */
  sleepStartSec: number;
  /** 醒来 Unix 秒 */
  sleepEndSec: number;
  /** 有效睡眠总时长（分钟，等于 deepMinutes + lightMinutes + remMinutes，不含清醒） */
  totalSleepMinutes: number;
  /** 深睡分钟数 */
  deepMinutes: number;
  /** 浅睡分钟数 */
  lightMinutes: number;
  /** 快速眼动 REM 分钟数 */
  remMinutes?: number;
  /** 睡眠期间清醒总分钟数 */
  awakeMinutes?: number;
  /** 睡眠期间苏醒次数 */
  awakeCount?: number;
  /** 可选睡眠质量等级（1..5） */
  sleepQuality?: number | null;
  /** 可选睡眠综合百分制评分（0..100） */
  sleepScore?: number | null;
  /** 可选睡眠效率百分比（0..100） */
  sleepEfficiency?: number | null;
  /** 是否为科学/精准睡眠（含 REM 或分钟级分期；无分期小睡如 CM nap 时为 false 且 stages 为空列表） */
  isPrecision?: boolean;
  /** 按时间顺序排列的睡眠分期明细（无分期明细的短小睡可为空数组） */
  stages: WSSleepStageSegment[];
  /** 来源设备协议类型（jw / cv / cm） */
  sourceVendor: WSVendor;
}

/** 向设备回写当日睡眠校准汇总（供支持睡眠屏显回写校准的 JW 设备使用，如小程序由后端算完睡眠后按需回写手表） */
export interface WSSleepSummarySyncPayload {
  /** 入睡时刻（距当天 00:00 分钟数 0..1439） */
  fallAsleepMinuteOfDay: number;
  /** 起床时刻（距当天 00:00 分钟数 0..1439） */
  wakeUpMinuteOfDay: number;
  /** 深睡总分钟数 */
  deepMinutes: number;
  /** 浅睡（含 REM 折算）总分钟数 */
  lightMinutes: number;
  /** 睡眠质量等级 0..5 */
  qualityLevel: number;
}

/** 心率采样记录（对应 ws_heart_rate_records 表） */
export interface WSHeartRateRecord {
  /** 所属业务用户 ID */
  userId: string;
  /** 源设备归一化 MAC */
  deviceMac: string;
  /** 采样 Unix 秒 */
  timestampSec: number;
  /** 心率值 (次/分钟) */
  bpm: number;
  /** 采样模式（auto / spot / continuous） */
  measureMode: WSMeasureMode;
}

/** 血压采样记录（对应 ws_blood_pressure_records 表，基准单位 mmHg） */
export interface WSBloodPressureRecord {
  /** 所属业务用户 ID */
  userId: string;
  /** 源设备归一化 MAC */
  deviceMac: string;
  /** 采样 Unix 秒 */
  timestampSec: number;
  /** 收缩压/高压 (mmHg) */
  systolicMmHg: number;
  /** 舒张压/低压 (mmHg) */
  diastolicMmHg: number;
  /** 可选伴随脉率 (bpm) */
  pulseBpm?: number | null;
  /** 是否为私人血压校准模式下测得 */
  isPrivateCalibrated?: boolean;
  /** 采样模式 */
  measureMode: WSMeasureMode;
}

/** 血氧饱和度采样记录（对应 ws_spo2_records 表） */
export interface WSSpO2Record {
  /** 所属业务用户 ID */
  userId: string;
  /** 源设备归一化 MAC */
  deviceMac: string;
  /** 采样 Unix 秒 */
  timestampSec: number;
  /** 血氧饱和度百分比 0..100 */
  spo2Percent: number;
  /** 可选呼吸暂停/低通气次数 */
  apneaEvents?: number | null;
  /** 采样模式 */
  measureMode: WSMeasureMode;
}

/** 血糖采样记录（对应 ws_blood_glucose_records 表，基准单位固定 mmol/L） */
export interface WSBloodGlucoseRecord {
  /** 所属业务用户 ID */
  userId: string;
  /** 源设备归一化 MAC */
  deviceMac: string;
  /** 采样 Unix 秒 */
  timestampSec: number;
  /** 血糖浓度（固定基准单位 mmol/L） */
  glucoseMmolL: number;
  /** 空腹/餐前/餐后状态 */
  mealState?: WSMealState;
  /** 是否经私人血糖校准 */
  isCalibrated?: boolean;
  /** 采样模式 */
  measureMode: WSMeasureMode;
}

/** 体温/腕温采样记录（对应 ws_temperature_records 表，基准单位固定摄氏度 °C） */
export interface WSTemperatureRecord {
  /** 所属业务用户 ID */
  userId: string;
  /** 源设备归一化 MAC */
  deviceMac: string;
  /** 采样 Unix 秒 */
  timestampSec: number;
  /** 核心推算体温 (°C) */
  bodyCelsius: number;
  /** 可选手腕皮肤表面温度 (°C) */
  skinCelsius?: number | null;
  /** 采样模式 */
  measureMode: WSMeasureMode;
}

/** 精神压力指数记录（对应 ws_pressure_records 表） */
export interface WSPressureRecord {
  /** 所属业务用户 ID */
  userId: string;
  /** 源设备归一化 MAC */
  deviceMac: string;
  /** 采样 Unix 秒 */
  timestampSec: number;
  /** 压力分值 0..100 */
  stressScore: number;
  /** 采样模式 */
  measureMode: WSMeasureMode;
}

/** 心率变异性 HRV 记录（对应 ws_hrv_records 表） */
export interface WSHrvRecord {
  /** 所属业务用户 ID */
  userId: string;
  /** 源设备归一化 MAC */
  deviceMac: string;
  /** 采样 Unix 秒 */
  timestampSec: number;
  /** HRV RMSSD 毫秒值 */
  rmssdMs: number;
  /** 可选综合健康指数 0..100 */
  hrvScore?: number | null;
  /** 采样模式 */
  measureMode: WSMeasureMode;
}

/** 尿酸与血脂代谢评估记录（对应 ws_metabolic_records 表） */
export interface WSMetabolicRecord {
  /** 所属业务用户 ID */
  userId: string;
  /** 源设备归一化 MAC */
  deviceMac: string;
  /** 采样 Unix 秒 */
  timestampSec: number;
  /** uricAcid 或 bloodLipid */
  metricKind: WSMetricType;
  /** 尿酸浓度 (μmol/L) */
  uricAcidUmolL?: number | null;
  /** 总胆固醇 (mmol/L) */
  totalCholesterolMmolL?: number | null;
  /** 甘油三酯 (mmol/L) */
  triglyceridesMmolL?: number | null;
  /** 高密度脂蛋白 (mmol/L) */
  hdlMmolL?: number | null;
  /** 低密度脂蛋白 (mmol/L) */
  ldlMmolL?: number | null;
  /** 是否经私人校准 */
  isCalibrated?: boolean;
  /** 采样模式 */
  measureMode: WSMeasureMode;
}

/** 运动记录分段时序采样项（严格对齐 Android CSSportInfo.RecordInfo 与小程序 WSSportData.recordList） */
export interface WSSportSampleItem {
  /** 分段开始时间（Unix 秒） */
  startTimeSec: number;
  /** 分段结束时间（Unix 秒） */
  endTimeSec: number;
  /** 分段持续时间（秒，对应 timeLength） */
  durationSec: number;
  /** 海拔（米） */
  altitudeMeters?: number;
  /** 步频（步/分钟） */
  stepFrequencySpm?: number;
  /** 跳绳频率（次/分钟） */
  jumpSpeedRpm?: number;
  /** 心率（次/分钟） */
  heartRateBpm?: number;
  /** 速度（米/秒） */
  speedMps?: number;
  /** 游泳摆臂/划水效率（次/分钟） */
  swimEfficiency?: number;
  /** 游泳划水频率（次/分钟，对应 trashFrequency） */
  strokeFrequency?: number;
}

/** 运动配速分段条目（严格对齐 Android CSSportInfo.PaceInfo 与小程序 WSSportData.paceList） */
export interface WSSportPaceItem {
  /** 配速段索引 */
  index: number;
  /** 当前配速段耗时（秒） */
  paceSec: number;
  /** 配速段尾差（米，非 0 表示尾段距离） */
  distanceTailMeters?: number;
  /** 单位类型（0: 米, 1: 公里） */
  unitType?: number;
  /** 每公里步数 */
  stepCount?: number;
}

/** 运动轨迹单个定位点（对齐 CSSportInfo.GpsPoint） */
export interface WSSportGpsTrackPoint {
  /** 定位秒时间戳 */
  timestampSec: number;
  /** 经度 */
  longitude: number;
  /** 纬度 */
  latitude: number;
  /** 海拔（米） */
  altitudeMeters?: number;
  /** 水平定位精度（米） */
  horizontalAccuracyMeters?: number;
}

/** App 侧伴随记录的运动 GPS 轨迹（统一 WGS84 坐标系，对齐 CSSportInfo.GpsInfo） */
export interface WSSportGpsTrack {
  /** 坐标系类型（统一保存 WGS84） */
  coordinateType?: string;
  /** 定位轨迹点列表 */
  points: WSSportGpsTrackPoint[];
}

/** 按需拉取的运动记录明细与配速序列 */
export interface WSSportDetail {
  /** 运动记录唯一标识 */
  sportId: string;
  /** 分段时序采样列表 */
  recordList: WSSportSampleItem[];
  /** 每公里配速分段列表 */
  paceList: WSSportPaceItem[];
}

/** 统一单次运动锻炼记录（严格对齐 Android CSSportInfo 与小程序 WSSportData，对应 ws_sport_records 表） */
export interface WSSportRecord {
  /** 所属业务用户 ID */
  userId: string;
  /** 源设备归一化 MAC */
  deviceMac: string;
  /** 运动记录唯一标识 */
  sportId: string;
  /** 统一运动类型枚举（整型 code 1..221） */
  sportType: WSSportType;
  /** 是否为戒指/手环自动识别的被动日常运动（false 为主动发起锻炼） */
  isAutoDetected?: boolean;
  /** 开始时间（Unix 秒） */
  startTimeSec: number;
  /** 结束时间（Unix 秒） */
  endTimeSec: number;
  /** 活动时长（秒） */
  activeTimeSec?: number;
  /** 总时长（秒） */
  totalTimeSec?: number;
  /** 有效运动时长（秒） */
  sportsTimeSec?: number;
  /** 总步数 */
  steps?: number;
  /** 运动距离（米） */
  distanceMeters?: number;
  /** 消耗热量 (kcal) */
  caloriesKcal?: number;
  /** 平均速度（米/秒） */
  avgSpeedMps?: number;
  /** 平均步频（步/分钟） */
  avgCadenceSpm?: number;
  /** 平均步幅（米，对应 avgCadenceDistance） */
  avgStrideMeters?: number;
  /** 平均心率（次/分钟） */
  avgHeartRateBpm?: number;
  /** 可选最大心率（次/分钟） */
  maxHeartRateBpm?: number | null;
  /** 时序分段采样列表 */
  recordList: WSSportSampleItem[];
  /** 配速分段列表 */
  paceList: WSSportPaceItem[];
  /** 可选 WGS84 GPS 轨迹 */
  gpsTrack?: WSSportGpsTrack | null;
  /** 来源设备协议类型（jw / cv / cm） */
  sourceVendor: WSVendor;
}

/** 设备保存的离线心电图记录摘要 */
export interface WSEcgSummary {
  /** ECG 记录唯一 ID */
  ecgId: string;
  /** 测量时间戳 */
  timestampSec: number;
  /** 平均心率 (bpm) */
  avgBpm: number;
  /** 采样率 Hz（如 125 / 250） */
  sampleRateHz: number;
  /** 记录持续秒数 */
  durationSec: number;
  /** 可选房颤/心律参考分类码 */
  diagnosisCode?: number | null;
}

/** 完整离线心电图记录（对应 ws_ecg_records 表，含微伏波形数组） */
export interface WSEcgWaveform {
  /** 所属业务用户 ID */
  userId: string;
  /** 源设备归一化 MAC */
  deviceMac: string;
  /** ECG 摘要信息 */
  summary: WSEcgSummary;
  /** 微伏 (μV) 级心电采样序列 */
  samplesUv: number[];
}

/** 单次同步批次或本地聚合查询返回的多类型健康数据包 */
export interface WSHistoryBundle {
  /** 步数时间片列表 */
  steps: WSStepRecord[];
  /** 完整睡眠会话列表（Android/iOS/Flutter 在 jw/cv/cm 设备下均产出完整会话；小程序仅在 cv/cm 下产出） */
  sleeps: WSSleepSession[];
  /** JW 离散睡眠状态点列表（仅小程序端连接 jw 设备同步时产出供后端合并计算；Android/iOS/Flutter 恒为空列表） */
  sleepPoints: WSSleepPoint[];
  /** 心率记录列表 */
  heartRates: WSHeartRateRecord[];
  /** 血压记录列表 */
  bloodPressures: WSBloodPressureRecord[];
  /** 血氧记录列表 */
  spo2s: WSSpO2Record[];
  /** 血糖记录列表 */
  bloodGlucoses: WSBloodGlucoseRecord[];
  /** 体温记录列表 */
  temperatures: WSTemperatureRecord[];
  /** 压力记录列表 */
  pressures: WSPressureRecord[];
  /** HRV 记录列表 */
  hrvs: WSHrvRecord[];
  /** 尿酸与血脂记录列表 */
  metabolics: WSMetabolicRecord[];
  /** 运动记录列表 */
  sports: WSSportRecord[];
  /** 身体电量/体力恢复度记录列表 */
  bodyEnergies: WSBodyEnergyRecord[];
  /** 静息呼吸率记录列表 */
  respiratoryRates: WSRespiratoryRateRecord[];
  /** OSA 睡眠呼吸暂停评估记录列表 */
  sleepApneas: WSSleepApneaRecord[];
}

/** 顶层离线数据库历史记录查询条件（deviceMac 不传时聚合查询该用户全部设备记录） */
export interface WSHistoryQuery {
  /** 业务用户 ID */
  userId: string;
  /** 可选筛选指定设备 MAC；不传则合并查询该用户手表+戒指等全部已同步设备 */
  deviceMac?: string | null;
  /** 起始 Unix 秒（闭区间） */
  startSec: number;
  /** 结束 Unix 秒（闭区间） */
  endSec: number;
  /** 可选最大返回条数 */
  limit?: number | null;
  /** 时间排序方向 */
  order?: WSSortOrder;
}

/** 在已认证的单设备 WSSession 上按时间范围快捷查询该设备本地历史数据 */
export interface WSScopedHistoryFilter {
  /** 起始 Unix 秒 */
  startSec: number;
  /** 结束 Unix 秒 */
  endSec: number;
  /** 排序方向 */
  order?: WSSortOrder;
}

/** 清理本地 ws_watch.db 数据与游标的作用域条件 */
export interface WSDeleteScopeParams {
  /** 业务用户 ID */
  userId: string;
  /** 可选指定设备 MAC；不传表示清空该用户下所有设备本地历史数据 */
  deviceMac?: string | null;
}

/** 身体电量 / 体力恢复度记录（0.0..100.0，对应 ws_body_energy_records 表） */
export interface WSBodyEnergyRecord {
  /** 所属业务用户 ID */
  userId: string;
  /** 源设备归一化 MAC */
  deviceMac: string;
  /** 采样 Unix 秒 */
  timestampSec: number;
  /** 体力/恢复度分值 0.0..100.0 */
  energyScore: number;
  /** 采样模式 */
  measureMode: WSMeasureMode;
}

/** 静息呼吸频率记录（对应 ws_respiratory_rate_records 表） */
export interface WSRespiratoryRateRecord {
  /** 所属业务用户 ID */
  userId: string;
  /** 源设备归一化 MAC */
  deviceMac: string;
  /** 采样 Unix 秒 */
  timestampSec: number;
  /** 每分钟呼吸次数 */
  breathsPerMin: number;
  /** 可选置信度标记 */
  highConfidence?: boolean | null;
  /** 采样模式 */
  measureMode: WSMeasureMode;
}

/** 睡眠呼吸暂停综合征 (OSA) 评估记录（对应 ws_sleep_apnea_records 表） */
export interface WSSleepApneaRecord {
  /** 所属业务用户 ID */
  userId: string;
  /** 源设备归一化 MAC */
  deviceMac: string;
  /** 评估生成时间戳 */
  timestampSec: number;
  /** OSA 风险等级 */
  osaLevel: number;
  /** 可选呼吸暂停低通气指数 (AHI) */
  ahi?: number | null;
  /** 可选氧减指数 (ODI) */
  odi?: number | null;
  /** 可选血氧饱和度下降次数 */
  oxygenDropCount?: number | null;
  /** 可选信号质量评分 */
  signalQuality?: number | null;
}

/** 手动点测完成时返回的强类型记录判别联合类型 */
export type WSMetricRecord = (WSHeartRateRecord & { readonly metric: "heartRate" }) | (WSSpO2Record & { readonly metric: "spO2" }) | (WSBloodPressureRecord & { readonly metric: "bloodPressure" }) | (WSBloodGlucoseRecord & { readonly metric: "bloodGlucose" }) | (WSTemperatureRecord & { readonly metric: "temperature" }) | (WSPressureRecord & { readonly metric: "pressure" }) | (WSHrvRecord & { readonly metric: "hrv" }) | (WSMetabolicRecord & { readonly metric: "uricAcid" }) | (WSMetabolicRecord & { readonly metric: "bloodLipid" }) | (WSEcgWaveform & { readonly metric: "ecg" }) | (WSBodyEnergyRecord & { readonly metric: "bodyEnergy" }) | (WSRespiratoryRateRecord & { readonly metric: "respiratoryRate" }) | (WSSleepApneaRecord & { readonly metric: "sleepApnea" });

export interface WSSyncDataListener {
  onStepsReceived?(records: WSStepRecord[]): void;
  onSleepsReceived?(records: WSSleepSession[]): void;
  onSleepPointsReceived?(records: WSSleepPoint[]): void;
  onHeartRatesReceived?(records: WSHeartRateRecord[]): void;
  onBloodPressuresReceived?(records: WSBloodPressureRecord[]): void;
  onSpO2sReceived?(records: WSSpO2Record[]): void;
  onBloodGlucosesReceived?(records: WSBloodGlucoseRecord[]): void;
  onTemperaturesReceived?(records: WSTemperatureRecord[]): void;
  onPressuresReceived?(records: WSPressureRecord[]): void;
  onHrvsReceived?(records: WSHrvRecord[]): void;
  onMetabolicsReceived?(records: WSMetabolicRecord[]): void;
  onSportsReceived?(records: WSSportRecord[]): void;
  onBodyEnergiesReceived?(records: WSBodyEnergyRecord[]): void;
  onRespiratoryRatesReceived?(records: WSRespiratoryRateRecord[]): void;
  onSleepApneasReceived?(records: WSSleepApneaRecord[]): void;
}

export interface WSSyncCommitHook {
  commit?(): Promise<void> | void;
}

export interface WSMeasureCallback<T> {
  onRealtimeValue?(data: T): void;
  onCompleted?(data: T): void;
  onFailed?(error: WSError): void;
}

export interface WSProgressCallback {
  onProgress?(progress: WSTransferProgress): void;
}

export interface WSLogSink {
  onLog?(entry: WSLogEntry): void;
}

/** SDK 顶层多设备中枢入口：管理扫描识别、多设备稳定会话池、全局无线电调度、多设备群发与本地离线数据库 */
export interface WSBleClient {
  readonly isInitialized: boolean;
  readonly isScanning: boolean;
  readonly adapterState: WSBleAdapterState;
  readonly sessions: WSSession[];
  readonly connectedSessions: WSSession[];
  readonly broadcast: WSBroadcastCoordinator;
  readonly history: WSHistoryRepository;
  onAdapterStateChanged(listener: (event: WSBleAdapterState) => void): UnsubscribeFn;
  onScanResults(listener: (event: WSScanDevice[]) => void): UnsubscribeFn;
  onScanError(listener: (event: WSError) => void): UnsubscribeFn;
  onSessionsChanged(listener: (event: WSSessionSnapshot[]) => void): UnsubscribeFn;
  onAnyDeviceInteractEvent(listener: (event: WSDeviceInteractEnvelope) => void): UnsubscribeFn;
  init(config?: WSClientConfig | null, logSink?: WSLogSink | null, transport?: WSTransport | null): Promise<void>;
  startScan(options?: WSScanOptions | null): Promise<void>;
  stopScan(): Promise<void>;
  openSession(target: WSSessionTarget): Promise<WSSession>;
  getSession(macOrDeviceId: string): WSSession | null;
  getSessionsByDeviceType(deviceType: WSDeviceType): WSSession[];
  closeSession(macOrDeviceId: string): Promise<void>;
  closeAllSessions(): Promise<void>;
  dispose(): Promise<void>;
}

/** 多设备全局状态同步群发协调器：自动筛选 phase==ready 且具备对应能力的会话并发下发 */
export interface WSBroadcastCoordinator {
  syncTime(time?: WSTimeSyncParams | null): Promise<WSBroadcastReport>;
  setUserProfile(profile: WSUserProfile): Promise<WSBroadcastReport>;
  setDisplayFormat(format: WSDisplayFormat): Promise<WSBroadcastReport>;
  setUnits(units: WSMeasurementUnits): Promise<WSBroadcastReport>;
  pushIncomingCall(call: WSIncomingCall): Promise<WSBroadcastReport>;
  updateCallState(state: WSCallState): Promise<WSBroadcastReport>;
  pushMessage(message: WSAppMessage): Promise<WSBroadcastReport>;
  pushWeather(weather: WSWeatherPayload): Promise<WSBroadcastReport>;
}

/** 本地内置 ws_watch.db 离线历史数据仓库（无需蓝牙连接即可按单设备或跨设备聚合查询） */
export interface WSHistoryRepository {
  querySteps(query: WSHistoryQuery): Promise<WSStepRecord[]>;
  querySleeps(query: WSHistoryQuery): Promise<WSSleepSession[]>;
  queryHeartRates(query: WSHistoryQuery): Promise<WSHeartRateRecord[]>;
  queryBloodPressures(query: WSHistoryQuery): Promise<WSBloodPressureRecord[]>;
  querySpO2s(query: WSHistoryQuery): Promise<WSSpO2Record[]>;
  queryBloodGlucoses(query: WSHistoryQuery): Promise<WSBloodGlucoseRecord[]>;
  queryTemperatures(query: WSHistoryQuery): Promise<WSTemperatureRecord[]>;
  queryPressures(query: WSHistoryQuery): Promise<WSPressureRecord[]>;
  queryHrvs(query: WSHistoryQuery): Promise<WSHrvRecord[]>;
  queryMetabolics(query: WSHistoryQuery, metricKind?: WSMetricType | null): Promise<WSMetabolicRecord[]>;
  querySports(query: WSHistoryQuery): Promise<WSSportRecord[]>;
  queryEcgs(query: WSHistoryQuery): Promise<WSEcgWaveform[]>;
  queryBodyEnergies(query: WSHistoryQuery): Promise<WSBodyEnergyRecord[]>;
  queryRespiratoryRates(query: WSHistoryQuery): Promise<WSRespiratoryRateRecord[]>;
  querySleepApneas(query: WSHistoryQuery): Promise<WSSleepApneaRecord[]>;
  deleteScopeData(scope: WSDeleteScopeParams): Promise<void>;
}

/** 单设备长生命周期稳定会话句柄（外稳内换：断线与自动重连期间实例与事件流持续存活） */
export interface WSSession {
  readonly sessionKey: string;
  readonly mac: string | null;
  readonly deviceId: string;
  readonly vendor: WSVendor | null;
  readonly deviceType: WSDeviceType;
  readonly state: WSSessionState;
  readonly capabilities: WSDeviceCapabilities | null;
  readonly settings: WSSettingsModule;
  readonly measure: WSMeasureModule;
  readonly sport: WSSportModule;
  readonly interact: WSInteractModule;
  readonly data: WSDataModule;
  readonly audio: WSAudioModule;
  readonly watchFace: WSWatchFaceModule;
  readonly ota: WSOtaModule;
  onStateChanged(listener: (event: WSSessionState) => void): UnsubscribeFn;
  connect(options: WSConnectOptions): Promise<void>;
  cancelConnect(): Promise<void>;
  authenticate(userId: string, password?: string | null): Promise<WSAuthResult>;
  forceBind(userId: string, options: WSConfirmOptions): Promise<WSAuthResult>;
  unbind(options: WSConfirmOptions): Promise<void>;
  factoryReset(options: WSConfirmOptions): Promise<WSOperationReceipt>;
  disconnect(): Promise<void>;
  readDeviceInfo(): Promise<WSDeviceInfo>;
  readCapabilities(): Promise<WSDeviceCapabilities>;
  overrideCapabilities(capabilities: WSDeviceCapabilities): void;
  readBattery(): Promise<WSBatteryInfo>;
  shutdown(options: WSConfirmOptions): Promise<WSOperationReceipt>;
  reboot(options: WSConfirmOptions): Promise<WSOperationReceipt>;
  clearData(options: WSConfirmOptions): Promise<WSOperationReceipt>;
  readRssi(): Promise<number>;
}

/** session.settings：系统时间、语言、单位、用户资料、屏幕、提醒、闹钟与通讯录管理 */
export interface WSSettingsModule {
  syncTime(params?: WSTimeSyncParams | null): Promise<WSOperationReceipt>;
  readLanguage(): Promise<WSLanguage>;
  setLanguage(language: WSLanguage): Promise<WSOperationReceipt>;
  readSupportedLanguages(): Promise<WSLanguage[]>;
  readDisplayFormat(): Promise<WSDisplayFormat>;
  setDisplayFormat(format: WSDisplayFormat): Promise<WSOperationReceipt>;
  readUnits(): Promise<WSMeasurementUnits>;
  setUnits(units: WSMeasurementUnits): Promise<WSOperationReceipt>;
  setUserProfile(profile: WSUserProfile): Promise<WSOperationReceipt>;
  readGoals(): Promise<WSActivityGoals>;
  setGoals(goals: WSActivityGoals): Promise<WSOperationReceipt>;
  readFemaleHealth(): Promise<WSFemaleHealthConfig>;
  setFemaleHealth(config: WSFemaleHealthConfig): Promise<WSOperationReceipt>;
  readBrightness(): Promise<number>;
  setBrightness(percent: number): Promise<WSOperationReceipt>;
  readScreenDuration(): Promise<number>;
  setScreenDuration(seconds: number): Promise<WSOperationReceipt>;
  readRaiseToWake(): Promise<WSTimeWindowConfig>;
  setRaiseToWake(config: WSTimeWindowConfig): Promise<WSOperationReceipt>;
  readDoNotDisturb(): Promise<WSTimeWindowConfig>;
  setDoNotDisturb(config: WSTimeWindowConfig): Promise<WSOperationReceipt>;
  readWearingWrist(): Promise<WSWearingWrist>;
  setWearingWrist(wrist: WSWearingWrist): Promise<WSOperationReceipt>;
  readPowerSaving(): Promise<boolean>;
  setPowerSaving(enabled: boolean): Promise<WSOperationReceipt>;
  readIntervalReminder(type: WSReminderType): Promise<WSIntervalReminderConfig>;
  setIntervalReminder(config: WSIntervalReminderConfig): Promise<WSOperationReceipt>;
  readAlarms(): Promise<WSAlarmList>;
  addAlarm(alarm: WSAlarm): Promise<WSOperationReceipt>;
  modifyAlarm(alarm: WSAlarm): Promise<WSOperationReceipt>;
  deleteAlarm(alarmId: number): Promise<WSOperationReceipt>;
  clearAlarms(): Promise<WSOperationReceipt>;
  readContacts(): Promise<WSContactList>;
  syncContacts(contacts: WSContact[]): Promise<WSOperationReceipt>;
  readSosContacts(): Promise<WSContactList>;
  setSosContacts(contacts: WSContact[]): Promise<WSOperationReceipt>;
  clearContacts(sosOnly: boolean): Promise<WSOperationReceipt>;
  setDeviceName(name: string): Promise<WSOperationReceipt>;
  readVibrationLevel(): Promise<WSVibrationLevel>;
  setVibrationLevel(level: WSVibrationLevel): Promise<WSOperationReceipt>;
  readIndicatorLight(): Promise<WSIndicatorLightConfig>;
  setIndicatorLight(config: WSIndicatorLightConfig): Promise<WSOperationReceipt>;
  readActivationInfo(): Promise<WSActivationInfo>;
  activateDevice(state: WSActivationState, activationCode: number): Promise<WSOperationReceipt>;
  readAlgorithmLicense(): Promise<WSAlgorithmLicenseInfo>;
  writeAlgorithmLicenseKey(licenseKey: string): Promise<WSOperationReceipt>;
}

/** session.measure：以 WSMetricType 枚举驱动全品类生理指标点测、自动监测、异常预警与私人校准 */
export interface WSMeasureModule {
  startHeartRateMeasure(callback: WSMeasureCallback<WSHeartRateRecord>): Promise<WSOperationReceipt>;
  stopHeartRateMeasure(): Promise<WSOperationReceipt>;
  startSpO2Measure(callback: WSMeasureCallback<WSSpO2Record>): Promise<WSOperationReceipt>;
  stopSpO2Measure(): Promise<WSOperationReceipt>;
  startBloodPressureMeasure(callback: WSMeasureCallback<WSBloodPressureRecord>, calibrationMode?: boolean | null): Promise<WSOperationReceipt>;
  stopBloodPressureMeasure(): Promise<WSOperationReceipt>;
  startTemperatureMeasure(callback: WSMeasureCallback<WSTemperatureRecord>): Promise<WSOperationReceipt>;
  stopTemperatureMeasure(): Promise<WSOperationReceipt>;
  startPressureMeasure(callback: WSMeasureCallback<WSPressureRecord>): Promise<WSOperationReceipt>;
  stopPressureMeasure(): Promise<WSOperationReceipt>;
  startHrvMeasure(callback: WSMeasureCallback<WSHrvRecord>): Promise<WSOperationReceipt>;
  stopHrvMeasure(): Promise<WSOperationReceipt>;
  startBloodGlucoseMeasure(callback: WSMeasureCallback<WSBloodGlucoseRecord>): Promise<WSOperationReceipt>;
  stopBloodGlucoseMeasure(): Promise<WSOperationReceipt>;
  setContinuousHeartRate(enabled: boolean): Promise<WSOperationReceipt>;
  queryMeasureStatus(): Promise<WSMeasureStatus>;
  readAllAutoMeasures(): Promise<WSAutoMeasureConfig[]>;
  readHeartRateAutoMeasure(): Promise<WSAutoMeasureConfig>;
  setHeartRateAutoMeasure(params: WSAutoMeasureParams): Promise<WSOperationReceipt>;
  readSpO2AutoMeasure(): Promise<WSAutoMeasureConfig>;
  setSpO2AutoMeasure(params: WSAutoMeasureParams): Promise<WSOperationReceipt>;
  readBloodPressureAutoMeasure(): Promise<WSAutoMeasureConfig>;
  setBloodPressureAutoMeasure(params: WSAutoMeasureParams): Promise<WSOperationReceipt>;
  readTemperatureAutoMeasure(): Promise<WSAutoMeasureConfig>;
  setTemperatureAutoMeasure(params: WSAutoMeasureParams): Promise<WSOperationReceipt>;
  readPressureAutoMeasure(): Promise<WSAutoMeasureConfig>;
  setPressureAutoMeasure(params: WSAutoMeasureParams): Promise<WSOperationReceipt>;
  readHrvAutoMeasure(): Promise<WSAutoMeasureConfig>;
  setHrvAutoMeasure(params: WSAutoMeasureParams): Promise<WSOperationReceipt>;
  readBloodGlucoseAutoMeasure(): Promise<WSAutoMeasureConfig>;
  setBloodGlucoseAutoMeasure(params: WSAutoMeasureParams): Promise<WSOperationReceipt>;
  readUricAcidAutoMeasure(): Promise<WSAutoMeasureConfig>;
  setUricAcidAutoMeasure(params: WSAutoMeasureParams): Promise<WSOperationReceipt>;
  readBloodFatAutoMeasure(): Promise<WSAutoMeasureConfig>;
  setBloodFatAutoMeasure(params: WSAutoMeasureParams): Promise<WSOperationReceipt>;
  readHeartRateAlert(): Promise<WSHeartRateAlertConfig>;
  setHeartRateAlert(config: WSHeartRateAlertConfig): Promise<WSOperationReceipt>;
  readSpO2Alert(): Promise<WSSpO2AlertConfig>;
  setSpO2Alert(config: WSSpO2AlertConfig): Promise<WSOperationReceipt>;
  readTemperatureAlert(): Promise<WSTemperatureAlertConfig>;
  setTemperatureAlert(config: WSTemperatureAlertConfig): Promise<WSOperationReceipt>;
  readBloodPressureAlert(): Promise<WSBloodPressureAlertConfig>;
  setBloodPressureAlert(config: WSBloodPressureAlertConfig): Promise<WSOperationReceipt>;
  readCalibration(metric: WSMetricType): Promise<WSCalibrationConfig>;
  setCalibration(config: WSCalibrationConfig): Promise<WSOperationReceipt>;
}

/** session.sport：设备端运动模式启停控制、断连状态恢复与实时运动流 */
export interface WSSportModule {
  onSportEvent(listener: (event: WSSportEvent) => void): UnsubscribeFn;
  readSupportedSports(): Promise<WSSportType[]>;
  querySportState(): Promise<WSSportSessionState>;
  startSport(sportType: WSSportType): Promise<WSOperationReceipt>;
  pauseSport(): Promise<WSOperationReceipt>;
  resumeSport(): Promise<WSOperationReceipt>;
  stopSport(): Promise<WSOperationReceipt>;
  setRealtimeSubscribed(enabled: boolean): Promise<WSOperationReceipt>;
  pushPhoneGps(point: WSGpsPoint): Promise<WSOperationReceipt>;
}

/** session.interact：消息来电、查找设备、遥控拍照、音乐控制与天气双向联动 */
export interface WSInteractModule {
  onInteractEvent(listener: (event: WSInteractEvent) => void): UnsubscribeFn;
  readSupportedMessageChannels(): Promise<ReadonlySet<WSAppChannel> | WSAppChannel[]>;
  readNotificationConfig(): Promise<WSNotificationConfig>;
  setNotificationConfig(config: WSNotificationConfig): Promise<WSOperationReceipt>;
  pushIncomingCall(call: WSIncomingCall): Promise<WSOperationReceipt>;
  updateCallState(state: WSCallState): Promise<WSOperationReceipt>;
  pushMessage(message: WSAppMessage): Promise<WSOperationReceipt>;
  deleteMessage(messageId: number): Promise<WSOperationReceipt>;
  clearMessages(): Promise<WSOperationReceipt>;
  findDevice(start: boolean): Promise<WSOperationReceipt>;
  ackFindPhoneStopped(): Promise<WSOperationReceipt>;
  setCameraMode(open: boolean): Promise<WSOperationReceipt>;
  updateMusicState(state: WSMusicState): Promise<WSOperationReceipt>;
  pushWeather(weather: WSWeatherPayload): Promise<WSOperationReceipt>;
  clearWeather(): Promise<WSOperationReceipt>;
  readTouchRemoteControl(): Promise<WSTouchRemoteConfig>;
  setTouchRemoteControl(config: WSTouchRemoteConfig): Promise<WSOperationReceipt>;
}

/** session.data：今日活动概览、唯一历史健康同步入口、运动详情与离线 ECG 拉取 */
export interface WSDataModule {
  queryTodaySummary(): Promise<WSTodaySummary>;
  syncHealthData(listener?: WSSyncDataListener | null, commitHook?: WSSyncCommitHook | null): Promise<void>;
  resetSyncCursor(): Promise<WSOperationReceipt>;
  fetchSportDetail(sportId: string): Promise<WSSportDetail>;
  fetchEcgRecords(): Promise<WSEcgSummary[]>;
  fetchEcgWaveform(ecgId: string): Promise<WSEcgWaveform>;
  queryLocalHistory(filter: WSScopedHistoryFilter): Promise<WSHistoryBundle>;
  pushSleepSummary(summary: WSSleepSummarySyncPayload): Promise<WSOperationReceipt>;
}

/** session.audio：带麦穿戴设备（AI 戒指 / 智能眼镜）端侧录音控制、文件下载与实时语音/翻译流子域 */
export interface WSAudioModule {
  onAudioEvent(listener: (event: WSAudioEvent) => void): UnsubscribeFn;
  readRecordingStatus(): Promise<WSRecordingStatus>;
  readRecordingConfig(): Promise<WSRecordingConfig>;
  setRecordingConfig(config: WSRecordingConfig): Promise<WSOperationReceipt>;
  startRecording(): Promise<WSOperationReceipt>;
  pauseRecording(): Promise<WSOperationReceipt>;
  stopRecording(): Promise<WSOperationReceipt>;
  readRealtimeStreamEnabled(): Promise<boolean>;
  setRealtimeStreamEnabled(enabled: boolean): Promise<WSOperationReceipt>;
  readStorageInfo(): Promise<WSRecordingStorageInfo>;
  listAudioFiles(): Promise<WSAudioFileEntry[]>;
  downloadAudioFile(fileName: string, onProgress?: WSProgressCallback | null): Promise<WSAudioFileData>;
  cancelDownload(): Promise<void>;
  deleteAudioFile(fileName: string): Promise<WSOperationReceipt>;
  clearAudioFiles(): Promise<WSOperationReceipt>;
  readRealtimeTranslationConfig(): Promise<WSRealtimeTranslationConfig>;
  setRealtimeTranslationEnabled(enabled: boolean): Promise<WSOperationReceipt>;
  pushTranslationPayload(encodedPayload: Uint8Array): Promise<WSOperationReceipt>;
}

/** session.watchFace：一期内置表盘查询与切换，二期自定义表盘资源下发 */
export interface WSWatchFaceModule {
  readWatchFaceState(): Promise<WSWatchFaceState>;
  setBuiltInWatchFace(slotIndex: number): Promise<WSOperationReceipt>;
  pushCustomWatchFace(payload: WSCustomWatchFacePayload, onProgress?: WSProgressCallback | null): Promise<void>;
}

/** session.ota：二期统一蓝牙芯片级固件升级模块契约 */
export interface WSOtaModule {
  startOta(firmwareBytes: Uint8Array, options?: WSOtaOptions | null, onProgress?: WSProgressCallback | null): Promise<void>;
  abortOta(): Promise<void>;
}

/** 无状态纯函数睡眠聚合器：将完整的 JW 离散睡眠状态点序列（0x01..0x04）切分并计算为标准 WSSleepSession 列表（Android/iOS/Flutter SDK 内部自动基于 ws_jw_sleep_points 调用，同时暴露给上层与测试向量复用） */
export interface WSSleepCalculator {
  aggregatePoints(points: WSSleepPoint[], options?: WSSleepAggregationOptions | null): WSSleepSession[];
}

export declare const WS_SDK_VERSION: string;
export declare const WSSleepCalculator: WSSleepCalculator;
export declare function createWSBleClient(options?: { runtime?: unknown }): WSBleClient;
