import Foundation
import WSBleSDK

enum DisplayLabels {
    static var isEnglish: Bool = false

    static func t(_ zh: String, _ en: String) -> String {
        isEnglish ? en : zh
    }

    /// Strips NUL and ASCII control characters (e.g. firmware trailing `\0`) for safe UI & accessibility rendering.
    static func sanitizeText(_ value: String?) -> String? {
        guard let value else { return nil }
        let scalars = value.unicodeScalars.filter { scalar in
            let v = scalar.value
            return v >= 0x20 && v != 0x7F
        }
        let cleaned = String(String.UnicodeScalarView(scalars)).trimmingCharacters(in: .whitespacesAndNewlines)
        return cleaned.isEmpty ? nil : cleaned
    }

    static func displayText(_ value: String?, fallback: String = "-") -> String {
        sanitizeText(value) ?? fallback
    }

    static func adapter(_ state: WSBleAdapterState) -> String {
        switch state {
        case .unknown: return t("蓝牙状态未知", "Bluetooth Unknown")
        case .poweredOff: return t("系统蓝牙已关闭", "Bluetooth Off")
        case .unauthorized: return t("缺少蓝牙或定位权限", "Permission Required")
        case .poweredOn: return t("蓝牙已开启", "Bluetooth On")
        @unknown default: return t("蓝牙状态未知", "Bluetooth Unknown")
        }
    }

    static func phase(_ phase: WSSessionPhase) -> String {
        switch phase {
        case .idle: return t("空闲", "Idle")
        case .connecting: return t("连接中", "Connecting")
        case .connected: return t("已连接", "Connected")
        case .authenticating: return t("鉴权中", "Authenticating")
        case .ready: return t("已就绪", "Ready")
        case .authRejected: return t("鉴权被拒", "Auth Rejected")
        case .reconnecting: return t("重连中", "Reconnecting")
        case .disconnected: return t("已断开", "Disconnected")
        case .failed: return t("连接失败", "Failed")
        case .disposed: return t("已销毁", "Disposed")
        @unknown default: return t("未知", "Unknown")
        }
    }

    static func vendor(_ vendor: WSVendor?) -> String {
        vendor?.rawValue.uppercased() ?? t("未知协议族", "Unknown")
    }

    static func deviceType(_ type: WSDeviceType?) -> String {
        switch type {
        case .watch: return t("手表", "Watch")
        case .band: return t("手环", "Band")
        case .screenlessBand: return t("无屏手环", "Screenless Band")
        case .ring: return t("戒指", "Ring")
        case .glasses: return t("眼镜", "Glasses")
        case .unknown, .none: return t("未知形态", "Wearable")
        @unknown default: return t("未知形态", "Wearable")
        }
    }

    static func charging(_ state: WSChargingState?) -> String {
        switch state {
        case .charging: return t("充电中", "Charging")
        case .full: return t("已充满", "Full")
        case .notCharging: return t("未充电", "Not Charging")
        case .unknown, .none: return t("充电状态未知", "Unknown")
        @unknown default: return t("充电状态未知", "Unknown")
        }
    }

    static func metric(_ type: WSMetricType) -> String {
        switch type {
        case .heartRate: return t("心率", "Heart Rate")
        case .spO2: return t("血氧", "SpO2")
        case .bloodPressure: return t("血压", "Blood Pressure")
        case .bloodGlucose: return t("血糖", "Glucose")
        case .temperature: return t("体温", "Temp")
        case .pressure: return t("压力", "Stress")
        case .hrv: return "HRV"
        case .ecg: return t("心电", "ECG")
        case .uricAcid: return t("尿酸", "Uric Acid")
        case .bloodLipid: return t("血脂", "Blood Lipid")
        default: return type.rawValue
        }
    }

    static func language(_ language: WSLanguage) -> String {
        switch language {
        case .zhHans: return t("简体中文", "Chinese (Simplified)")
        case .zhHant: return t("繁体中文", "Chinese (Traditional)")
        case .en: return t("英语", "English")
        case .ja: return t("日语", "Japanese")
        case .ko: return t("韩语", "Korean")
        default: return language.rawValue
        }
    }

    static func channel(_ channel: WSAppChannel) -> String {
        switch channel {
        case .phoneCall: return t("来电", "Phone Call")
        case .sms: return t("短信", "SMS")
        case .wechat: return t("微信", "WeChat")
        case .qq: return "QQ"
        case .other: return t("其他", "Other")
        default: return channel.rawValue
        }
    }

    // Derived from SDK public docs: docs/{zh,en}/ios/04-enums-and-errors.md (WSSportType)
    private static let sportNames: [String: (String, String)] = [
        "gpsWalking": ("GPS散步", "GPS Walking"),
        "gpsRunning": ("GPS跑步", "GPS Running"),
        "gpsCycling": ("GPS室外骑行", "GPS Outdoor Cycling"),
        "gpsTrailRunning": ("GPS越野跑", "GPS Trail Running"),
        "gpsOnFoot": ("GPS徒步", "GPS Hiking"),
        "walking": ("散步", "Walking"),
        "running": ("长跑", "Distance Running"),
        "cycling": ("户外骑行", "Outdoor Cycling"),
        "skipping": ("跳绳", "Jump Rope"),
        "badminton": ("羽毛球", "Badminton"),
        "basketball": ("篮球", "Basketball"),
        "football": ("足球", "Football / Soccer"),
        "swimming": ("游泳", "Swimming"),
        "climbing": ("登山", "Mountaineering"),
        "tennis": ("网球", "Tennis"),
        "rugby": ("橄榄球", "Rugby"),
        "golf": ("高尔夫", "Golf"),
        "yoga": ("瑜伽", "Yoga"),
        "fitness": ("健身", "Fitness"),
        "baseball": ("棒球", "Baseball"),
        "elliptical": ("椭圆机", "Elliptical"),
        "indoorCycling": ("室内骑行", "Indoor Cycling"),
        "freeTraining": ("自由训练", "Free Training"),
        "rowingMachine": ("划船机", "Rowing Machine"),
        "waterPolo": ("水球", "Water Polo"),
        "otherWaterSports": ("水上运动", "Water Sports"),
        "paddleBoarding": ("桨板冲浪", "Paddleboarding"),
        "waterSkiing": ("划船", "Boating"),
        "kayaking": ("皮划艇", "Kayaking"),
        "powerboating": ("摩托艇", "Powerboating"),
        "finswimming": ("蹼泳", "Finswimming"),
        "diving": ("跳水", "Diving"),
        "artisticSwimming": ("花样游泳", "Artistic Swimming"),
        "snorkeling": ("潜水", "Snorkeling / Scuba Diving"),
        "kitesurfing": ("风筝冲浪", "Kitesurfing"),
        "openWaterSwim": ("开放水域游泳", "Open Water Swimming"),
        "rockClimbing": ("攀岩", "Rock Climbing"),
        "skateboarding": ("滑板", "Skateboarding"),
        "rollerSkating": ("轮滑", "Roller Skating"),
        "parkour": ("跑酷", "Parkour"),
        "atv": ("沙滩车", "ATV"),
        "paragliding": ("滑翔伞", "Paragliding"),
        "triathlon": ("铁人三项", "Triathlon"),
        "trailRunning": ("越野跑", "Trail Running"),
        "kabaddi": ("卡巴迪", "Kabaddi"),
        "stairClimber": ("爬楼机", "Stair Climber"),
        "stairClimbing": ("爬楼梯", "Stair Climbing"),
        "stepper": ("踏步机", "Stepper"),
        "coreTraining": ("核心训练", "Core Training"),
        "flexibility": ("柔韧训练", "Flexibility Training"),
        "pilates": ("普拉提", "Pilates"),
        "gymnastics": ("体操", "Gymnastics"),
        "stretching": ("拉伸", "Stretching"),
        "strength": ("力量训练", "Strength Training"),
        "crossTraining": ("交叉训练", "Cross Training"),
        "aerobics": ("健身操", "Aerobics"),
        "physicalTraining": ("体能训练", "Physical Training"),
        "wallBall": ("墙球", "Wall Ball"),
        "dumbbells": ("哑铃", "Dumbbells"),
        "barbell": ("杠铃", "Barbell"),
        "deadlift": ("硬拉", "Deadlift"),
        "upperBody": ("上肢训练", "Upper Body Training"),
        "sitUps": ("仰卧起坐", "Sit-ups"),
        "functionalTraining": ("功能性训练", "Functional Training"),
        "burpee": ("波比跳", "Burpee"),
        "back": ("背部训练", "Back Training"),
        "lowerBody": ("下肢训练", "Lower Body Training"),
        "abs": ("腰腹训练", "Abs Training"),
        "hiit": ("高强度间歇训练", "High-Intensity Interval Training (HIIT)"),
        "indoorWalking": ("室内步行", "Indoor Walking"),
        "indoorRunning": ("室内跑步", "Indoor Running"),
        "weightlifting": ("举重", "Weightlifting"),
        "squareDancing": ("广场舞", "Square Dancing"),
        "bellyDance": ("肚皮舞", "Belly Dance"),
        "ballet": ("芭蕾舞", "Ballet"),
        "zumba": ("尊巴", "Zumba"),
        "latinDance": ("拉丁舞", "Latin Dance"),
        "streetDance": ("街舞", "Street Dance"),
        "folkDance": ("民族舞", "Folk Dance"),
        "jazzDance": ("爵士舞", "Jazz Dance"),
        "boxing": ("拳击", "Boxing"),
        "wrestling": ("摔跤", "Wrestling"),
        "martialArts": ("武术", "Martial Arts"),
        "taiChi": ("太极", "Tai Chi"),
        "muayThai": ("泰拳", "Muay Thai"),
        "judo": ("柔道", "Judo"),
        "taekwondo": ("跆拳道", "Taekwondo"),
        "karate": ("空手道", "Karate"),
        "kickboxing": ("自由搏击", "Kickboxing"),
        "fencing": ("击剑", "Fencing"),
        "kendo": ("剑术", "Kendo"),
        "volleyball": ("排球", "Volleyball"),
        "softball": ("垒球", "Softball"),
        "hockey": ("曲棍球", "Hockey"),
        "tableTennis": ("乒乓球", "Table Tennis"),
        "cricket": ("地板球", "Floorball"),
        "handball": ("手球", "Handball"),
        "squash": ("壁球", "Squash"),
        "billiards": ("台球", "Billiards"),
        "shuttlecock": ("毽球", "Shuttlecock"),
        "beachSoccer": ("沙滩足球", "Beach Soccer"),
        "beachVolleyball": ("沙滩排球", "Beach Volleyball"),
        "sepakTakraw": ("藤球", "Sepak Takraw"),
        "bowling": ("保龄球", "Bowling"),
        "iceSkating": ("户外滑冰", "Outdoor Ice Skating"),
        "curling": ("冰壶", "Curling"),
        "otherWinterSports": ("雪上运动", "Snow Sports"),
        "snowmobile": ("雪地摩托", "Snowmobile"),
        "iceHockey": ("冰球", "Ice Hockey"),
        "bobsleigh": ("雪车", "Bobsleigh"),
        "sledding": ("雪橇", "Sledding"),
        "skiing": ("滑雪", "Skiing"),
        "archery": ("射箭", "Archery"),
        "darts": ("飞镖", "Darts"),
        "tugOfWar": ("拔河", "Tug of War"),
        "hulaHoop": ("呼啦圈", "Hula Hoop"),
        "kiteFlying": ("放风筝", "Kite Flying"),
        "houseRiding": ("马术运动", "Equestrian"),
        "frisbee": ("飞盘", "Frisbee"),
        "fishing": ("钓鱼", "Fishing"),
        "athletics": ("田径", "Athletics"),
        "autoRacing": ("赛车", "Auto Racing"),
        "outdoorRunning": ("户外跑步", "Outdoor Running"),
        "outdoorWalk": ("户外步行", "Outdoor Walking"),
        "gymBall": ("健身球", "Gym Ball"),
        "squatTraining": ("深蹲训练", "Squat Training"),
        "dance": ("舞蹈", "Dance"),
        "sports": ("竞技", "Competitive Sports"),
        "balls": ("球类", "Ball Sports"),
        "fitnessGame": ("健身游戏", "Fitness Game"),
        "freeTime": ("自由活动", "Free Activity"),
        "floorExercise": ("自由体操", "Floor Exercise"),
        "horizontalbar": ("单杠", "Horizontal Bar"),
        "parallelbars": ("双杠", "Parallel Bars"),
        "trampoline": ("蹦床", "Trampoline"),
        "marathon": ("马拉松", "Marathon"),
        "pushUps": ("俯卧撑", "Push-ups"),
        "baseballSoftball": ("棒垒球", "Baseball / Softball"),
        "rowing": ("赛艇", "Rowing"),
        "strongwalk": ("健走", "Brisk Walking"),
        "treadmill": ("跑步机", "Treadmill"),
        "racewalking": ("竞走", "Race Walking"),
        "mountainbiking": ("山地骑行", "Mountain Biking"),
        "bmx": ("小轮车", "BMX"),
        "orienteering": ("定向越野", "Orienteering"),
        "hunt": ("打猎", "Hunting"),
        "motocross": ("越野摩托", "Motocross"),
        "spinningbike": ("动感单车", "Spinning Bike"),
        "indoorfitness": ("室内健身", "Indoor Fitness"),
        "mixedaerobic": ("混合有氧", "Mixed Aerobics"),
        "groupgymnastics": ("团体操", "Group Gymnastics"),
        "steppingtraining": ("踏步训练", "Stepping Training"),
        "battlerope": ("战绳", "Battle Rope"),
        "ballroomdancing": ("交际舞", "Ballroom Dancing"),
        "hiphopdance": ("嘻哈舞", "Hip-Hop Dance"),
        "poledancing": ("钢管舞", "Pole Dancing"),
        "breakdance": ("霹雳舞", "Breakdance"),
        "moderndance": ("现代舞", "Modern Dance"),
        "disco": ("迪斯科", "Disco"),
        "tapdance": ("踢踏舞", "Tap Dance"),
        "jujitsu": ("柔术", "Jujitsu"),
        "croquet": ("门球", "Croquet"),
        "polo": ("马球", "Polo"),
        "dodgeball": ("躲避球", "Dodgeball"),
        "indoorsoccer": ("室内足球", "Indoor Soccer"),
        "sandbagball": ("沙包球", "Beanbag Toss"),
        "bocceball": ("地掷球", "Bocce Ball"),
        "jaileyball": ("回力球", "Jai Alai"),
        "dragonboat": ("龙舟", "Dragon Boat"),
        "drifting": ("漂流", "Rafting"),
        "waterskiing": ("滑水", "Water Skiing"),
        "snowboarding": ("双板滑雪", "Downhill Skiing (Two Skis)"),
        "snowboard": ("单板滑雪", "Snowboarding"),
        "alpineskiing": ("高山滑雪", "Alpine Skiing"),
        "crosscountryskiing": ("越野滑雪", "Cross-Country Skiing"),
        "orienteeringski": ("定向滑雪", "Ski Orienteering"),
        "bathlon": ("冬季两项", "Biathlon"),
        "indoorskating": ("室内滑冰", "Indoor Ice Skating"),
        "snowshoeing": ("雪鞋健行", "Snowshoeing"),
        "shuttlecockkicking": ("踢毽子", "Jianzi (Shuttlecock Kicking)"),
        "esports": ("电子竞技", "Esports"),
        "wanderingmachine": ("漫步机", "Air Walker"),
        "swing": ("秋千", "Swing"),
        "shuffleboard": ("沙狐球", "Shuffleboard"),
        "tablesoccer": ("桌上足球", "Table Soccer / Foosball"),
        "somatosensorygame": ("体感游戏", "Motion-Sensing Game"),
        "internationalchess": ("国际象棋", "Chess"),
        "draughts": ("国际跳棋", "Checkers / Draughts"),
        "go": ("围棋", "Go"),
        "bridge": ("桥牌", "Bridge"),
        "boardgame": ("桌游", "Board Game"),
        "climbingthestairs": ("爬楼", "Climbing Stairs"),
        "drive": ("驾车", "Driving"),
        "seatedpush": ("坐姿推举", "Seated Press"),
        "seatedchestpress": ("坐姿胸部推举", "Seated Chest Press"),
        "fullspeedrun": ("全速跑", "Sprint Running"),
        "variablespeedrun": ("变速跑", "Interval / Variable-Speed Running"),
        "raceriding": ("赛场骑行", "Track Cycling"),
        "militarychess": ("军棋", "Luzhanqi (Military Chess)"),
        "mahjong": ("麻将", "Mahjong"),
        "poker": ("扑克", "Poker"),
        "gobang": ("五子棋", "Gomoku / Five in a Row"),
        "chinesechess": ("中国象棋", "Chinese Chess (Xiangqi)"),
        "highjump": ("跳高", "High Jump"),
        "longjump": ("跳远", "Long Jump"),
        "spinningtop": ("打陀螺", "Spinning Top"),
        "surfing": ("冲浪", "Surfing"),
        "kettlebellTraining": ("壶铃训练", "Kettlebell Training"),
        "indoorSurfing": ("室内冲浪", "Indoor Surfing"),
        "versusGame": ("对战游戏", "Versus Game"),
        "sailingSports": ("帆船运动", "Sailing"),
        "plankSupport": ("平板支撑", "Plank"),
        "outdoorTrekking": ("户外徒步", "Outdoor Trekking"),
        "poolSwimming": ("泳池游泳", "Pool Swimming"),
        "scooter": ("滑板车", "Scooter"),
        "mma": ("综合格斗", "Mixed Martial Arts (MMA)"),
        "lacrosse": ("袋棍球", "Lacrosse"),
        "parachuting": ("跳伞", "Parachuting"),
        "bungeeJumping": ("蹦极", "Bungee Jumping"),
        "obstacleRace": ("障碍赛", "Obstacle Race"),
        "breathTraining": ("呼吸训练", "Breathing Training"),
    ]

    enum SportCategory: String, CaseIterable, Identifiable {
        case all
        case runWalk
        case cycling
        case ball
        case fitness
        case water
        case outdoor
        case other

        var id: String { rawValue }

        var icon: String {
            switch self {
            case .all: return "🏅"
            case .runWalk: return "🏃"
            case .cycling: return "🚴"
            case .ball: return "🏀"
            case .fitness: return "🏋️"
            case .water: return "🏊"
            case .outdoor: return "🏔️"
            case .other: return "⚡"
            }
        }

        var label: String {
            switch self {
            case .all: return DisplayLabels.t("全部", "All")
            case .runWalk: return DisplayLabels.t("跑步健走", "Run & Walk")
            case .cycling: return DisplayLabels.t("骑行", "Cycling")
            case .ball: return DisplayLabels.t("球类", "Ball")
            case .fitness: return DisplayLabels.t("健身", "Fitness")
            case .water: return DisplayLabels.t("水上", "Water")
            case .outdoor: return DisplayLabels.t("户外", "Outdoor")
            case .other: return DisplayLabels.t("其他", "Other")
            }
        }
    }

    static func sportCategoryAndIcon(_ type: WSSportType) -> (SportCategory, String) {
        let zh = sportNames[type.rawValue]?.0 ?? ""
        if zh.contains("泳") || zh.contains("水") || zh.contains("冲浪") || zh.contains("划船") || zh.contains("皮划艇") || zh.contains("桨板") || zh.contains("帆船") || zh.contains("摩托艇") || zh.contains("潜水") {
            return (.water, "🏊")
        }
        if zh.contains("骑行") || zh.contains("单车") {
            return (.cycling, "🚴")
        }
        if zh.contains("跑") || zh.contains("步") || zh.contains("走") || zh.contains("竞走") {
            return (.runWalk, (zh.contains("走") || zh.contains("散步")) ? "🚶" : "🏃")
        }
        if zh.contains("羽毛球") { return (.ball, "🏸") }
        if zh.contains("篮球") { return (.ball, "🏀") }
        if zh.contains("足球") { return (.ball, "⚽") }
        if zh.contains("乒乓") { return (.ball, "🏓") }
        if zh.contains("网球") { return (.ball, "🎾") }
        if zh.contains("高尔夫") { return (.ball, "⛳") }
        if zh.contains("球") { return (.ball, "🏐") }
        if zh.contains("登山") || zh.contains("徒步") || zh.contains("攀岩") || zh.contains("越野") || zh.contains("滑雪") || zh.contains("滑板") || zh.contains("轮滑") || zh.contains("跳伞") || zh.contains("蹦极") || zh.contains("铁人") {
            return (.outdoor, "🏔️")
        }
        if zh.contains("瑜伽") || zh.contains("普拉提") { return (.fitness, "🧘") }
        if zh.contains("跳绳") { return (.fitness, "🪢") }
        if zh.contains("拳击") || zh.contains("格斗") || zh.contains("跆拳道") || zh.contains("空手道") { return (.fitness, "🥊") }
        if zh.contains("舞") { return (.fitness, "💃") }
        if zh.contains("训练") || zh.contains("健身") || zh.contains("哑铃") || zh.contains("杠铃") || zh.contains("硬拉") || zh.contains("推举") || zh.contains("划船机") || zh.contains("椭圆机") || zh.contains("踏步") || zh.contains("爬楼") || zh.contains("平板") || zh.contains("拉伸") || zh.contains("操") || zh.contains("呼吸") {
            return (.fitness, "🏋️")
        }
        return (.other, "⚡")
    }

    static func sport(_ type: WSSportType) -> String {
        if let pair = sportNames[type.rawValue] {
            return isEnglish ? pair.1 : pair.0
        }
        return type.rawValue
    }

    static func sportRun(_ state: WSSportRunState) -> String {
        switch state {
        case .idle: return t("空闲", "Idle")
        case .running: return t("运动中", "Running")
        case .paused: return t("已暂停", "Paused")
        case .ended: return t("已结束", "Ended")
        @unknown default: return t("空闲", "Idle")
        }
    }

    static func timeSec(_ sec: Int64) -> String {
        let date = Date(timeIntervalSince1970: TimeInterval(sec))
        let formatter = DateFormatter()
        formatter.dateFormat = "MM-dd HH:mm:ss"
        return formatter.string(from: date)
    }

    static func clock(_ sec: Int64) -> String {
        let date = Date(timeIntervalSince1970: TimeInterval(sec))
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm"
        return formatter.string(from: date)
    }
}
