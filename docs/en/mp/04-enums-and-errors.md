**English** | [简体中文](../../zh/mp/04-enums-and-errors.md)

# Enums & Error Codes (Mini Program / uni-app (JS / TypeScript))

> **SDK Version**: `1.3.0+20261230.155322` | **Target Platform**: Mini Program / uni-app (JS / TypeScript)


## 1. Unified Error Codes (`WSErrorCode`)

| Error Code | Numeric Code | Retryable | Description |
| :--- | :---: | :---: | :--- |
| `NOT_INITIALIZED` | `1001` | No | `client.init()` has not been called yet |
| `CLIENT_DISPOSED` | `1002` | No | The client instance has been disposed |
| `SESSION_DISPOSED` | `1003` | No | The single-device session has been disposed via `closeSession` or `unbind` |
| `SESSION_LIMIT_REACHED` | `1004` | No | Exceeded the `maxConnectedDevices` concurrent active device limit |
| `NOT_CONNECTED` | `1005` | Yes | No physical Bluetooth connection is currently established |
| `NOT_READY` | `1006` | Yes | Physically connected, but `authenticate` has not yet completed to enter the `ready` phase |
| `BLE_UNSUPPORTED` | `2001` | No | The current host hardware or runtime environment does not support BLE |
| `BLE_POWERED_OFF` | `2002` | Yes | System Bluetooth is turned off |
| `BLE_UNAUTHORIZED` | `2003` | No | Missing system Bluetooth or location permissions |
| `DEVICE_IN_USE` | `2004` | Yes | The underlying Coordinator detected that the lease for the same device is already held (e.g., during exclusive diagnostics or OTA) |
| `CONNECT_TIMEOUT` | `2005` | Yes | Physical connection, service discovery, or notification subscription handshake timed out |
| `CONNECT_CANCELLED` | `2006` | No | The caller actively cancelled the connection via `cancelConnect` |
| `GATT_SETUP_FAILED` | `2007` | Yes | The peripheral is missing required protocol GATT Services or Characteristics |
| `TRANSPORT_DISCONNECTED` | `2008` | Yes | The physical Bluetooth link disconnected mid-command or mid-stream |
| `AUTH_REJECTED` | `3001` | No | Login/binding was rejected by the device (e.g., already bound to another account or incorrect device PIN) |
| `BIND_CONFIRM_TIMEOUT` | `3002` | Yes | Timed out waiting for the user to tap confirm on the device screen to complete binding |
| `CONFIRMATION_REQUIRED` | `3003` | No | High-risk operations such as unbinding or factory reset were called without explicitly passing `confirmed=true` |
| `INVALID_ARGUMENT` | `4001` | No | Parameter out of range, invalid format, or missing required field |
| `FEATURE_NOT_SUPPORTED` | `4002` | No | The current device, firmware, or platform does not support this capability (including offline SQLite queries on Mini Program) |
| `SDK_NOT_IMPLEMENTED` | `4003` | No | Capability reserved in the contract but not yet delivered in this SDK version (e.g., Phase 2 custom watch faces) |
| `QUEUE_FULL` | `4004` | Yes | The session's outbound frame queue is full; back off and retry |
| `WRITE_FAILED` | `4005` | Yes | Underlying GATT characteristic write failed or single-packet write timed out |
| `L1_ACK_TIMEOUT` | `4006` | Yes | L1 frame retries exhausted without receiving a device ACK |
| `DEVICE_NACK_OR_BUSY` | `4007` | Yes | The device returned NACK or is in a mutually exclusive busy state (e.g., rejecting spot measurement while charging or exercising) |
| `REPLY_TIMEOUT` | `4008` | Yes | Timed out waiting for the device's L2 business response packet |
| `PROTOCOL_DECODE_ERROR` | `4009` | No | Inbound packet length, CRC, or business field decoding error |
| `SYNC_BUSY` | `4010` | Yes | The current session is syncing historical data; re-entrant sync or concurrent manual spot measurement is rejected |
| `MEASURE_NOT_WORN` | `4011` | Yes | The device detected that it is not worn or worn too loosely during manual spot measurement |
| `MEASURE_CANCELLED_BY_DEVICE` | `4012` | Yes | The device actively cancelled or exited the current manual spot measurement |
| `MEASURE_FAILED` | `4013` | Yes | The device reported that this manual spot measurement failed (weak signal, low battery, or unmet preconditions) |
| `MEASURE_TIMEOUT` | `4014` | Yes | Manual spot measurement timed out without receiving a valid result |
| `STORAGE_IO_ERROR` | `5001` | Yes | Built-in `ws_watch.db` or cursor persistence read/write failed (sync cursor advancement was blocked) |
| `COMMIT_HOOK_FAILED` | `5002` | Yes | The host-provided `commit` persistence callback threw an exception (sync cursor advancement was blocked) |

---

## 2. Enum Definitions

### WSVendor

Device protocol type identifier (WS SDK uniformly supports four device protocol types: CM, CV, JW, and CS; specific form factors such as watches and rings are automatically detected and adapted by the SDK).

| Enum Value | Description |
| :--- | :--- |
| `jw` | JW protocol device |
| `cv` | CV protocol device |
| `cm` | CM protocol device |
| `cs` | CS protocol device (HoneyProtocol / RTL8773G) |

### WSBleAdapterState

Host system Bluetooth adapter and permission state.

| Enum Value | Description |
| :--- | :--- |
| `unknown` | Initial unknown state |
| `poweredOff` | System Bluetooth is turned off |
| `unauthorized` | Missing system Bluetooth or location permissions |
| `poweredOn` | Bluetooth is powered on with required permissions; ready for scanning and connecting |

### WSDeviceType

Physical device form factor (provided directly if identifiable from scan advertisements; otherwise populated by `readDeviceInfo` after connecting).

| Enum Value | Description |
| :--- | :--- |
| `watch` | Smartwatch |
| `band` | Smart band with display |
| `screenlessBand` | Screenless smart band |
| `ring` | Smart ring |
| `glasses` | Smart glasses |
| `unknown` | Unknown wearable form factor |

### WSConnectMode

Session connection management mode.

| Enum Value | Description |
| :--- | :--- |
| `once` | One-shot temporary connection (no automatic retry on disconnect or handshake failure; suitable for QR pairing or debug consoles) |
| `autoReconnect` | Persistent managed reconnection (automatically reconnects and re-authenticates back to `ready` upon unexpected disconnection) |

### WSSessionPhase

Single-device session lifecycle state machine.

| Enum Value | Description |
| :--- | :--- |
| `idle` | Session created but connection not yet initiated, or connection was cancelled |
| `connecting` | Establishing physical GATT connection, negotiating MTU, and subscribing to notifications |
| `connected` | Physical byte channel is ready; business authentication not yet performed |
| `authenticating` | Performing login / first-time binding handshake and basic info sync |
| `ready` | Session is fully ready for all business commands and data sync |
| `authRejected` | Login or binding was rejected by the device (auto-reconnect stops; awaiting UI intervention) |
| `reconnecting` | Waiting for or performing backoff reconnection in `autoReconnect` mode |
| `disconnected` | Physical connection disconnected (handle remains alive and can call `connect` again) |
| `failed` | Connection handshake failed in `once` mode |
| `disposed` | Session permanently closed and destroyed (terminal state after `closeSession` / `unbind`) |

### WSAuthAction

Follow-up user interaction required from the upper layer when authentication is not ready (`phase == authRejected`).

| Enum Value | Description |
| :--- | :--- |
| `none` | Already ready or no extra authentication interaction needed |
| `confirmForceBind` | Device is already bound to another account or PIN; prompt the user to decide whether to clear old data and call `session.forceBind(userId, confirmed=true)`, or call `disconnect()` to cancel |
| `inputPassword` | Device connection password or PIN is incorrect; prompt the user for the correct password and retry `session.authenticate(userId, password)` on the current connection |
| `confirmOnDevice` | User must tap to confirm binding on the device |

### WSConfirmationLevel

Actual confirmation level upon completion of a write/control operation; one-way blind writes must never be disguised as verified.

| Enum Value | Description |
| :--- | :--- |
| `written` | Only completed system Bluetooth stack write (no frame-level ACK or business reply) |
| `acked` | Received transport-layer L1 frame-level ACK from the device |
| `replied` | Received explicit business-layer L2 success response from the device |
| `verified` | Automatically read back after writing and verified that fields match |

### WSMetricType

Unified physiological and environmental health metric type enum.

| Enum Value | Description |
| :--- | :--- |
| `heartRate` | Heart rate |
| `spO2` | Blood oxygen saturation (SpO2) |
| `bloodPressure` | Blood pressure |
| `bloodGlucose` | Blood glucose |
| `temperature` | Body / wrist temperature |
| `pressure` | Mental stress index |
| `hrv` | Heart rate variability (HRV) |
| `ecg` | Electrocardiogram (ECG) |
| `uricAcid` | Uric acid |
| `bloodLipid` | Blood lipid panel (4-item) |
| `heatStress` | Heat stress index |
| `bodyEnergy` | Body battery / physical recovery score (0..100) |
| `respiratoryRate` | Resting respiratory rate (breaths/min) |
| `sleepApnea` | Sleep apnea risk (OSA / AHI / ODI) |

### WSMeasureMode

Source mode of a health measurement record.

| Enum Value | Description |
| :--- | :--- |
| `auto` | Generated by scheduled automatic device monitoring |
| `spot` | Generated by a single manual spot measurement initiated by the user or app |
| `continuous` | Generated by continuous real-time monitoring |

### WSMeasureFailureReason

Reason for interruption or failure of a manual spot measurement.

| Enum Value | Description |
| :--- | :--- |
| `notWearing` | Device removed or not in contact with skin |
| `motionArtifact` | Excessive movement interference during measurement |
| `deviceBusy` | Device is busy (e.g., charging, exercising, or another measurement is in progress) |
| `timeout` | Device measurement timed out without producing a value |
| `aborted` | Actively exited or cancelled by the user or device |
| `protocolError` | Malformed protocol packet |

### WSChargingState

Battery charging state.

| Enum Value | Description |
| :--- | :--- |
| `notCharging` | Not charging (discharging) |
| `charging` | Charging |
| `full` | Fully charged |
| `unknown` | Firmware reports battery level only without distinguishing charging state |

### WSGender

Biological sex (used for stride length and basal metabolic calorie calculations).

| Enum Value | Description |
| :--- | :--- |
| `male` | Male |
| `female` | Female |
| `other` | Other / unspecified (mapped per protocol default) |

### WSWearingWrist

Wearing hand preference.

| Enum Value | Description |
| :--- | :--- |
| `left` | Left wrist |
| `right` | Right wrist |

### WSDateFormat

Date display order on the device.

| Enum Value | Description |
| :--- | :--- |
| `ymd` | Year-Month-Day |
| `mdy` | Month-Day-Year |
| `dmy` | Day-Month-Year |

### WSTemperatureUnit

Temperature display unit.

| Enum Value | Description |
| :--- | :--- |
| `celsius` | Celsius (°C) |
| `fahrenheit` | Fahrenheit (°F) |

### WSBloodGlucoseUnit

Blood glucose display unit.

| Enum Value | Description |
| :--- | :--- |
| `mmolL` | Millimoles per liter (mmol/L) |
| `mgdL` | Milligrams per deciliter (mg/dL) |

### WSBloodPressureUnit

Blood pressure display unit.

| Enum Value | Description |
| :--- | :--- |
| `mmHg` | Millimeters of mercury (mmHg) |
| `kPa` | Kilopascals (kPa) |

### WSUricAcidUnit

Uric acid display unit.

| Enum Value | Description |
| :--- | :--- |
| `umolL` | Micromoles per liter (μmol/L) |
| `mgdL` | Milligrams per deciliter (mg/dL) |

### WSBloodLipidUnit

Blood lipid display unit.

| Enum Value | Description |
| :--- | :--- |
| `mmolL` | Millimoles per liter (mmol/L) |
| `mgdL` | Milligrams per deciliter (mg/dL) |

### WSLanguage

Unified device UI language enum (aligned with all 35 languages in Mini Program `LanguageType.js`; see `mappings-language.json` for bidirectional mappings).

| Enum Value | Description |
| :--- | :--- |
| `zhHans` | Simplified Chinese |
| `zhHant` | Traditional Chinese |
| `en` | English |
| `ja` | Japanese |
| `ko` | Korean |
| `de` | German |
| `ru` | Russian |
| `es` | Spanish |
| `it` | Italian |
| `fr` | French |
| `vi` | Vietnamese |
| `pt` | Portuguese |
| `th` | Thai |
| `pl` | Polish |
| `sv` | Swedish |
| `tr` | Turkish |
| `nl` | Dutch |
| `cs` | Czech |
| `ar` | Arabic |
| `hu` | Hungarian |
| `el` | Greek |
| `ro` | Romanian |
| `sk` | Slovak |
| `id` | Indonesian |
| `ptBr` | Brazilian Portuguese |
| `hr` | Croatian |
| `lt` | Lithuanian |
| `uk` | Ukrainian |
| `hi` | Hindi |
| `he` | Hebrew |
| `da` | Danish |
| `fa` | Persian |
| `fi` | Finnish |
| `ms` | Malay |
| `koKp` | Korean (North) |

### WSReminderType

Periodic health behavior reminder type.

| Enum Value | Description |
| :--- | :--- |
| `sedentary` | Sedentary reminder |
| `drinkWater` | Drink water reminder |
| `handWash` | Hand washing reminder |
| `medication` | Medication reminder |

### WSAppChannel

Standard app notification channel enum (internally mapped to protocol-specific switch bitmaps).

| Enum Value | Description |
| :--- | :--- |
| `phoneCall` | Incoming call |
| `sms` | SMS |
| `wechat` | WeChat |
| `qq` | QQ |
| `whatsapp` | WhatsApp |
| `facebook` | Facebook |
| `messenger` | Messenger |
| `instagram` | Instagram |
| `twitter` | X / Twitter |
| `telegram` | Telegram |
| `line` | LINE |
| `skype` | Skype |
| `kakaoTalk` | KakaoTalk |
| `snapchat` | Snapchat |
| `linkedin` | LinkedIn |
| `tiktok` | TikTok / Douyin |
| `youtube` | YouTube |
| `gmail` | Gmail / Email |
| `outlook` | Outlook |
| `calendar` | Calendar events |
| `dingTalk` | DingTalk |
| `feishu` | Feishu / Lark |
| `wecom` | WeCom |
| `other` | Other app notifications |

### WSCallState

Phone call state synchronization enum.

| Enum Value | Description |
| :--- | :--- |
| `incoming` | Incoming call ringing |
| `answered` | Call answered |
| `rejected` | Call rejected |
| `ended` | Call ended / hung up |
| `missed` | Missed call |

### WSCallAction

Incoming call action triggered from the wearable device.

| Enum Value | Description |
| :--- | :--- |
| `answer` | Answer incoming call |
| `reject` | Reject / hang up call |
| `mute` | Mute incoming call |

### WSMusicPlayState

Phone music playback state.

| Enum Value | Description |
| :--- | :--- |
| `paused` | Paused |
| `playing` | Playing |
| `stopped` | Stopped |

### WSMusicAction

Music control action triggered from the wearable device.

| Enum Value | Description |
| :--- | :--- |
| `play` | Play |
| `pause` | Pause |
| `togglePlayPause` | Toggle play/pause |
| `previous` | Previous track |
| `next` | Next track |
| `volumeUp` | Volume up |
| `volumeDown` | Volume down |

### WSWeatherCode

Unified weather condition code.

| Enum Value | Description |
| :--- | :--- |
| `clear` | Clear / Sunny |
| `partlyCloudy` | Partly cloudy |
| `cloudy` | Cloudy |
| `overcast` | Overcast |
| `lightRain` | Light rain |
| `moderateRain` | Moderate rain |
| `heavyRain` | Heavy rain / Rainstorm |
| `thunderstorm` | Thunderstorm |
| `sleet` | Sleet |
| `lightSnow` | Light snow |
| `heavySnow` | Heavy snow / Blizzard |
| `fog` | Fog |
| `haze` | Haze |
| `sandstorm` | Sandstorm / Dust |
| `windy` | Windy |
| `unknown` | Unknown weather |

### WSSportType

Unified workout and sport type enum (strictly aligned with integer codes `1..221` of Android `CSSportInfo` and Mini Program `WSSportType`; see `mappings-sport.json` for bidirectional conversion across all three protocols).

| Enum Value | Wire Value / Code | Description |
| :--- | :---: | :--- |
| `unknown` | `0` | Fallback value for unknown or unmapped sport types |
| `gpsWalking` | `1` | GPS Walking |
| `gpsRunning` | `2` | GPS Running |
| `gpsCycling` | `3` | GPS Outdoor Cycling |
| `gpsTrailRunning` | `4` | GPS Trail Running |
| `gpsOnFoot` | `5` | GPS Hiking |
| `walking` | `6` | Walking |
| `running` | `7` | Distance Running |
| `cycling` | `8` | Outdoor Cycling |
| `skipping` | `9` | Jump Rope |
| `badminton` | `10` | Badminton |
| `basketball` | `11` | Basketball |
| `football` | `12` | Football / Soccer |
| `swimming` | `13` | Swimming |
| `climbing` | `14` | Mountaineering |
| `tennis` | `15` | Tennis |
| `rugby` | `16` | Rugby |
| `golf` | `17` | Golf |
| `yoga` | `18` | Yoga |
| `fitness` | `19` | Fitness |
| `baseball` | `20` | Baseball |
| `elliptical` | `21` | Elliptical |
| `indoorCycling` | `22` | Indoor Cycling |
| `freeTraining` | `23` | Free Training |
| `rowingMachine` | `24` | Rowing Machine |
| `waterPolo` | `25` | Water Polo |
| `otherWaterSports` | `26` | Water Sports |
| `paddleBoarding` | `27` | Paddleboarding |
| `waterSkiing` | `28` | Boating |
| `kayaking` | `29` | Kayaking |
| `powerboating` | `30` | Powerboating |
| `finswimming` | `31` | Finswimming |
| `diving` | `32` | Diving |
| `artisticSwimming` | `33` | Artistic Swimming |
| `snorkeling` | `34` | Snorkeling / Scuba Diving |
| `kitesurfing` | `35` | Kitesurfing |
| `openWaterSwim` | `36` | Open Water Swimming |
| `rockClimbing` | `37` | Rock Climbing |
| `skateboarding` | `38` | Skateboarding |
| `rollerSkating` | `39` | Roller Skating |
| `parkour` | `40` | Parkour |
| `atv` | `41` | ATV |
| `paragliding` | `42` | Paragliding |
| `triathlon` | `43` | Triathlon |
| `trailRunning` | `44` | Trail Running |
| `kabaddi` | `45` | Kabaddi |
| `stairClimber` | `46` | Stair Climber |
| `stairClimbing` | `47` | Stair Climbing |
| `stepper` | `48` | Stepper |
| `coreTraining` | `49` | Core Training |
| `flexibility` | `50` | Flexibility Training |
| `pilates` | `51` | Pilates |
| `gymnastics` | `52` | Gymnastics |
| `stretching` | `53` | Stretching |
| `strength` | `54` | Strength Training |
| `crossTraining` | `55` | Cross Training |
| `aerobics` | `56` | Aerobics |
| `physicalTraining` | `57` | Physical Training |
| `wallBall` | `58` | Wall Ball |
| `dumbbells` | `59` | Dumbbells |
| `barbell` | `60` | Barbell |
| `deadlift` | `61` | Deadlift |
| `upperBody` | `62` | Upper Body Training |
| `sitUps` | `63` | Sit-ups |
| `functionalTraining` | `64` | Functional Training |
| `burpee` | `65` | Burpee |
| `back` | `66` | Back Training |
| `lowerBody` | `67` | Lower Body Training |
| `abs` | `68` | Abs Training |
| `hiit` | `69` | High-Intensity Interval Training (HIIT) |
| `indoorWalking` | `70` | Indoor Walking |
| `indoorRunning` | `71` | Indoor Running |
| `weightlifting` | `72` | Weightlifting |
| `squareDancing` | `73` | Square Dancing |
| `bellyDance` | `74` | Belly Dance |
| `ballet` | `75` | Ballet |
| `zumba` | `76` | Zumba |
| `latinDance` | `77` | Latin Dance |
| `streetDance` | `78` | Street Dance |
| `folkDance` | `79` | Folk Dance |
| `jazzDance` | `80` | Jazz Dance |
| `boxing` | `81` | Boxing |
| `wrestling` | `82` | Wrestling |
| `martialArts` | `83` | Martial Arts |
| `taiChi` | `84` | Tai Chi |
| `muayThai` | `85` | Muay Thai |
| `judo` | `86` | Judo |
| `taekwondo` | `87` | Taekwondo |
| `karate` | `88` | Karate |
| `kickboxing` | `89` | Kickboxing |
| `fencing` | `90` | Fencing |
| `kendo` | `91` | Kendo |
| `volleyball` | `92` | Volleyball |
| `softball` | `93` | Softball |
| `hockey` | `94` | Hockey |
| `tableTennis` | `95` | Table Tennis |
| `cricket` | `96` | Floorball |
| `handball` | `97` | Handball |
| `squash` | `98` | Squash |
| `billiards` | `99` | Billiards |
| `shuttlecock` | `100` | Shuttlecock |
| `beachSoccer` | `101` | Beach Soccer |
| `beachVolleyball` | `102` | Beach Volleyball |
| `sepakTakraw` | `103` | Sepak Takraw |
| `bowling` | `104` | Bowling |
| `iceSkating` | `105` | Outdoor Ice Skating |
| `curling` | `106` | Curling |
| `otherWinterSports` | `107` | Snow Sports |
| `snowmobile` | `108` | Snowmobile |
| `iceHockey` | `109` | Ice Hockey |
| `bobsleigh` | `110` | Bobsleigh |
| `sledding` | `111` | Sledding |
| `skiing` | `112` | Skiing |
| `archery` | `113` | Archery |
| `darts` | `114` | Darts |
| `tugOfWar` | `115` | Tug of War |
| `hulaHoop` | `116` | Hula Hoop |
| `kiteFlying` | `117` | Kite Flying |
| `houseRiding` | `118` | Equestrian |
| `frisbee` | `119` | Frisbee |
| `fishing` | `120` | Fishing |
| `athletics` | `121` | Athletics |
| `autoRacing` | `122` | Auto Racing |
| `outdoorRunning` | `123` | Outdoor Running |
| `outdoorWalk` | `124` | Outdoor Walking |
| `gymBall` | `125` | Gym Ball |
| `squatTraining` | `126` | Squat Training |
| `dance` | `127` | Dance |
| `sports` | `128` | Competitive Sports |
| `balls` | `129` | Ball Sports |
| `fitnessGame` | `130` | Fitness Game |
| `freeTime` | `131` | Free Activity |
| `floorExercise` | `132` | Floor Exercise |
| `horizontalbar` | `133` | Horizontal Bar |
| `parallelbars` | `134` | Parallel Bars |
| `trampoline` | `135` | Trampoline |
| `marathon` | `136` | Marathon |
| `pushUps` | `137` | Push-ups |
| `baseballSoftball` | `138` | Baseball / Softball |
| `rowing` | `139` | Rowing |
| `strongwalk` | `140` | Brisk Walking |
| `treadmill` | `141` | Treadmill |
| `racewalking` | `142` | Race Walking |
| `mountainbiking` | `143` | Mountain Biking |
| `bmx` | `144` | BMX |
| `orienteering` | `145` | Orienteering |
| `hunt` | `146` | Hunting |
| `motocross` | `147` | Motocross |
| `spinningbike` | `148` | Spinning Bike |
| `indoorfitness` | `149` | Indoor Fitness |
| `mixedaerobic` | `150` | Mixed Aerobics |
| `groupgymnastics` | `151` | Group Gymnastics |
| `steppingtraining` | `152` | Stepping Training |
| `battlerope` | `153` | Battle Rope |
| `ballroomdancing` | `154` | Ballroom Dancing |
| `hiphopdance` | `155` | Hip-Hop Dance |
| `poledancing` | `156` | Pole Dancing |
| `breakdance` | `157` | Breakdance |
| `moderndance` | `158` | Modern Dance |
| `disco` | `159` | Disco |
| `tapdance` | `160` | Tap Dance |
| `jujitsu` | `161` | Jujitsu |
| `croquet` | `162` | Croquet |
| `polo` | `163` | Polo |
| `dodgeball` | `164` | Dodgeball |
| `indoorsoccer` | `165` | Indoor Soccer |
| `sandbagball` | `166` | Beanbag Toss |
| `bocceball` | `167` | Bocce Ball |
| `jaileyball` | `168` | Jai Alai |
| `dragonboat` | `169` | Dragon Boat |
| `drifting` | `170` | Rafting |
| `waterskiing` | `171` | Water Skiing |
| `snowboarding` | `172` | Downhill Skiing (Two Skis) |
| `snowboard` | `173` | Snowboarding |
| `alpineskiing` | `174` | Alpine Skiing |
| `crosscountryskiing` | `175` | Cross-Country Skiing |
| `orienteeringski` | `176` | Ski Orienteering |
| `bathlon` | `177` | Biathlon |
| `indoorskating` | `178` | Indoor Ice Skating |
| `snowshoeing` | `179` | Snowshoeing |
| `shuttlecockkicking` | `180` | Jianzi (Shuttlecock Kicking) |
| `esports` | `181` | Esports |
| `wanderingmachine` | `182` | Air Walker |
| `swing` | `183` | Swing |
| `shuffleboard` | `184` | Shuffleboard |
| `tablesoccer` | `185` | Table Soccer / Foosball |
| `somatosensorygame` | `186` | Motion-Sensing Game |
| `internationalchess` | `187` | Chess |
| `draughts` | `188` | Checkers / Draughts |
| `go` | `189` | Go |
| `bridge` | `190` | Bridge |
| `boardgame` | `191` | Board Game |
| `climbingthestairs` | `192` | Climbing Stairs |
| `drive` | `193` | Driving |
| `seatedpush` | `194` | Seated Press |
| `seatedchestpress` | `195` | Seated Chest Press |
| `fullspeedrun` | `196` | Sprint Running |
| `variablespeedrun` | `197` | Interval / Variable-Speed Running |
| `raceriding` | `198` | Track Cycling |
| `militarychess` | `199` | Luzhanqi (Military Chess) |
| `mahjong` | `200` | Mahjong |
| `poker` | `201` | Poker |
| `gobang` | `202` | Gomoku / Five in a Row |
| `chinesechess` | `203` | Chinese Chess (Xiangqi) |
| `highjump` | `204` | High Jump |
| `longjump` | `205` | Long Jump |
| `spinningtop` | `206` | Spinning Top |
| `surfing` | `207` | Surfing |
| `kettlebellTraining` | `208` | Kettlebell Training |
| `indoorSurfing` | `209` | Indoor Surfing |
| `versusGame` | `210` | Versus Game |
| `sailingSports` | `211` | Sailing |
| `plankSupport` | `212` | Plank |
| `outdoorTrekking` | `213` | Outdoor Trekking |
| `poolSwimming` | `214` | Pool Swimming |
| `scooter` | `215` | Scooter |
| `mma` | `216` | Mixed Martial Arts (MMA) |
| `lacrosse` | `217` | Lacrosse |
| `parachuting` | `218` | Parachuting |
| `bungeeJumping` | `219` | Bungee Jumping |
| `obstacleRace` | `220` | Obstacle Race |
| `breathTraining` | `221` | Breathing Training |

### WSSportRunState

Device-side workout session execution state.

| Enum Value | Description |
| :--- | :--- |
| `idle` | No active workout |
| `running` | Workout in progress |
| `paused` | Workout paused |
| `ended` | Workout ended |

### WSSleepPointMode

Raw mode code for discrete sleep state transition points in the JW protocol (exposed only when syncing JW devices on Mini Program; Android/iOS/Flutter merge these internally into `WSSleepSession`).

| Enum Value | Wire Value / Code | Description |
| :--- | :---: | :--- |
| `light` | `1` | `0x01`: Entered light sleep |
| `deep` | `2` | `0x02`: Entered deep sleep |
| `awake` | `3` | `0x03`: Awake / exited sleep (including fixed 20:00 evening monitoring start point and wake-up end point) |
| `rem` | `4` | `0x04`: Entered rapid eye movement (REM) sleep |

### WSSleepStageType

Standard sleep stage type.

| Enum Value | Description |
| :--- | :--- |
| `awake` | Awake |
| `light` | Light sleep |
| `deep` | Deep sleep |
| `rem` | Rapid eye movement (REM) |

### WSMealState

Pre-meal / post-meal tag for blood glucose measurements.

| Enum Value | Description |
| :--- | :--- |
| `unspecified` | Unspecified |
| `fasting` | Fasting |
| `beforeMeal` | Before meal |
| `afterMeal` | After meal |

### WSBroadcastSkipReason

Reason a device was skipped during a multi-device broadcast operation.

| Enum Value | Description |
| :--- | :--- |
| `notReady` | The session is not currently in the `ready` phase |
| `unsupported` | The device's capability profile does not support this operation |

### WSSortOrder

Time sort order for historical record queries.

| Enum Value | Description |
| :--- | :--- |
| `asc` | Ascending by time |
| `desc` | Descending by time |

### WSLogLevel

SDK log and frame-level trace output level.

| Enum Value | Description |
| :--- | :--- |
| `none` | Disable logging |
| `error` | Errors only |
| `warn` | Warnings and above |
| `info` | Key session and business lifecycle events |
| `frameTrace` | Includes raw inbound/outbound transport frame hex dumps and ACK/retransmission details |

### WSVibrationLevel

Device vibration motor intensity level.

| Enum Value | Description |
| :--- | :--- |
| `off` | Vibration off |
| `weak` | Weak |
| `medium` | Medium |
| `strong` | Strong |

### WSLightEffect

LED indicator lighting effect mode for screenless rings, bands, and glasses.

| Enum Value | Description |
| :--- | :--- |
| `off` | All off |
| `solid` | Solid on |
| `breathing` | Breathing |
| `flashing` | Flashing |
| `red` | Red light |
| `green` | Green light |
| `blue` | Blue light |

### WSTouchControlMode

Physical gesture trigger mode for rings and glasses.

| Enum Value | Description |
| :--- | :--- |
| `touch` | Touch swipe / tap |
| `tap` | Knock / tap sensing |

### WSRemoteControlTarget

Target phone application scenario for ring/glasses touch remote control.

| Enum Value | Description |
| :--- | :--- |
| `none` | Remote control off |
| `camera` | Camera shutter capture |
| `shortVideo` | Short-video swipe up/down and like |
| `mediaPlayer` | Music / video player control |
| `ebook` | E-book reader page turning |
| `slides` | Presentation slide navigation |

### WSEbookPageDirection

Page-turning direction mode for e-book reader remote control.

| Enum Value | Description |
| :--- | :--- |
| `upDown` | Up / Down page turning |
| `leftRight` | Left / Right page turning |
| `other` | Other / default mode |

### WSActivationState

Device factory activation state.

| Enum Value | Description |
| :--- | :--- |
| `notActivated` | Not activated |
| `activating` | First-time binding activation in progress |
| `activated` | Officially activated |

### WSRecordingState

On-device microphone recording state.

| Enum Value | Description |
| :--- | :--- |
| `idle` | Idle (not recording) |
| `recording` | Recording in progress |
| `paused` | Recording paused |

### WSAudioFormat

Audio encoding format for on-device recording storage or streaming.

| Enum Value | Description |
| :--- | :--- |
| `opus` | OPUS compressed encoding |
| `mp3` | MP3 encoding |
| `wav` | WAV container |
| `pcm` | Raw PCM samples |
