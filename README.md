# Báo Cáo Dự Án: Horse Racing Game (Đua Ngựa Championship)

**Môn học:** PRM393  
**Phiên bản:** 1.0.0  
**Nền tảng:** Flutter (Android / Windows / Web)

---

## 1. Tổng Quan Dự Án

Ứng dụng game đua ngựa đặt cược viết bằng Flutter. Người dùng đăng nhập, chọn ngựa, đặt cược số tiền, xem cuộc đua diễn ra bằng animation thời gian thực và nhận/mất tiền theo kết quả. Toàn bộ dữ liệu lưu cục bộ trên thiết bị, không cần backend.

---

## 2. Công Nghệ Sử Dụng

| Công nghệ | Phiên bản | Mục đích |
|---|---|---|
| **Flutter SDK** | ^3.11.0 (Dart) | Framework UI đa nền tảng |
| **Provider** | ^6.1.2 | Quản lý state toàn app (ChangeNotifier) |
| **shared_preferences** | ^2.5.0 | Lưu trữ dữ liệu người dùng cục bộ |
| **audioplayers** | ^6.1.0 | Phát âm thanh hiệu ứng trong game |
| **path_provider** | ^2.1.5 | Truy cập đường dẫn file hệ thống |
| **Material 3** | (Flutter built-in) | Hệ thống thiết kế UI |
| **CustomPainter** | (Flutter built-in) | Vẽ ngựa và hiệu ứng bằng Canvas API |

---

## 3. Kiến Trúc Dự Án

```
lib/
├── main.dart              # Điểm khởi chạy, cấu hình theme, routing
├── models/
│   └── game_models.dart   # Các class dữ liệu (Horse, Bet, GameState...)
├── services/
│   ├── auth_service.dart  # Xác thực người dùng (đăng nhập/đăng ký)
│   ├── game_bloc.dart     # State management trung tâm (GameBloc)
│   ├── race_engine.dart   # Thuật toán mô phỏng cuộc đua
│   ├── sound_service.dart # Tạo và phát âm thanh procedurally
│   └── storage_service.dart # Lưu số dư / đếm số cuộc đua
├── screens/
│   ├── login_screen.dart    # Màn hình đăng nhập
│   ├── register_screen.dart # Màn hình đăng ký
│   ├── home_screen.dart     # Màn hình chủ (ví tiền, menu)
│   ├── betting_screen.dart  # Màn hình chọn ngựa và đặt cược
│   ├── race_screen.dart     # Màn hình xem cuộc đua trực tiếp
│   ├── result_screen.dart   # Màn hình kết quả
│   └── history_screen.dart  # Lịch sử các cuộc đua
└── widgets/
    ├── running_horse.dart   # Widget + Painter vẽ ngựa chạy
    ├── horse_bet_card.dart  # Card chọn ngựa để đặt cược
    └── betslip_panel.dart   # Panel tóm tắt các khoản cược
```

---

## 4. Các Model Dữ Liệu (models/game_models.dart)

### `enum GamePhase`
Trạng thái vòng đời của game:
- `home` → Màn hình chủ
- `betting` → Đang chọn cược
- `racing` → Đang đua
- `result` → Xem kết quả

### `class Horse`
Đại diện một con ngựa tham gia đua.

| Trường | Kiểu | Mô tả |
|---|---|---|
| `number` | `int` | Số thứ tự ngựa (1–6) |
| `name` | `String` | Tên ngựa (tiếng Việt) |
| `odds` | `double` | Tỷ lệ thưởng (1.5x – 6.0x) |
| `color` | `Color` | Màu thân ngựa hiển thị |
| `saddleColor` | `Color` | Màu yên ngựa |

**Hàm quan trọng:**
- `Horse.generateRaceHorses(int seed)` — Tạo ngẫu nhiên 6 con ngựa cho mỗi giải đấu, dùng seed để đảm bảo kết quả tái hiện được.

### `class Bet`
Một khoản đặt cược của người chơi.
- `potentialWin` (getter) — Tính tiền thắng tiềm năng: `odds × stake`

### `class RaceRecord`
Lưu lịch sử một cuộc đua: thứ tự về đích, số tiền cược, thắng/thua, thời gian chơi.

### `class GameState`
Trạng thái tổng thể của game trong một phiên chơi.
- `totalStake` (getter) — Tổng tiền đã đặt
- `canPlaceBet` (getter) — Kiểm tra điều kiện đặt cược
- `copyWith(...)` — Tạo bản sao với các trường được cập nhật (immutable pattern)

### `class _SeededRandom`
Triển khai `Random` với thuật toán LCG (Linear Congruential Generator) để kết quả xáo trộn ngựa có thể tái hiện theo seed.

---

## 5. Các Service

### `AuthService` (services/auth_service.dart)

Quản lý tài khoản người dùng, lưu vào `SharedPreferences` dạng JSON.

| Hàm | Mô tả |
|---|---|
| `login(username, password)` | Xác thực tài khoản, trả về thông tin user hoặc null |
| `register(username, password, displayName)` | Tạo tài khoản mới, kiểm tra trùng tên |
| `logout()` | Xóa session hiện tại |
| `getCurrentUser()` | Lấy thông tin user đang đăng nhập |
| `updateBalance(username, newBalance)` | Cập nhật số dư vào storage |
| `updateRaceCount(username, raceCount)` | Cập nhật số cuộc đua đã chơi |
| `resetBalance(username)` | Reset số dư về 1.000 VND |
| `_hash(String s)` | Hash mật khẩu đơn giản (polynomial rolling hash) |
| `_normalizeKey(String s)` | Chuẩn hóa username (lowercase + trim) |

> **Lưu ý:** Dữ liệu user lưu dạng `Map<String, dynamic>` encode thành JSON string, key là username đã chuẩn hóa.

---

### `GameBloc` (services/game_bloc.dart)

Trung tâm quản lý state — kế thừa `ChangeNotifier`, được inject vào toàn app qua `Provider`.

| Hàm | Mô tả |
|---|---|
| `_init()` | Khởi tạo: load user hiện tại, thiết lập state ban đầu |
| `login(username, password)` | Đăng nhập, cập nhật state và phát âm thanh coin |
| `register(username, password, displayName)` | Đăng ký tài khoản mới |
| `logout()` | Đăng xuất, reset state |
| `goToBetting()` | Chuyển sang phase đặt cược, tạo danh sách ngựa mới |
| `addBet(horse, stake)` | Thêm/cập nhật cược cho một con ngựa |
| `removeBet(horseNumber)` | Xóa cược của một con ngựa, hoàn lại tiền |
| `startRace()` | Kích hoạt phase đua, tính kết quả, cập nhật lịch sử |
| `skipRace()` | Bỏ qua animation, kết thúc ngay lập tức |
| `goHome()` | Quay về màn hình chủ |
| `resetGame()` | Reset số dư về 1.000, xóa tiến trình |
| `_saveToAuth()` | Lưu số dư và số cuộc đua vào AuthService |
| `playCountdown/Win/Lose/...()` | Các wrapper gọi SoundService |

**Getters:**
- `state` — `GameState` hiện tại
- `currentUser` — `UserModel` đang đăng nhập
- `isLoading` — Trạng thái loading
- `isLoggedIn` — Trạng thái đăng nhập

### `class UserModel` (trong game_bloc.dart)
Data class lưu thông tin người dùng trong memory: `username`, `displayName`, `balance`, `raceCount`, `createdAt`.

---

### `RaceSimulator` (services/race_engine.dart)

Thuật toán mô phỏng vật lý cuộc đua.

| Hàm | Mô tả |
|---|---|
| `RaceSimulator.simulateRace(horses, seed)` | Mô phỏng toàn bộ cuộc đua, trả về `RaceResult` |
| `_findWinnerIdx(...)` | Xác định ngựa về nhất (xử lý trường hợp về cùng lúc) |
| `_computeFinishOrder(...)` | Sắp xếp thứ tự về đích của tất cả ngựa |

**Thuật toán:** Track dài 600 đơn vị, chia 3 giai đoạn:
1. **Giai đoạn bằng nhau** (0–70%): Tốc độ ngẫu nhiên, tất cả cạnh tranh ngang nhau
2. **Giai đoạn chuyển tiếp** (70–85%): Ngựa odds thấp (dễ thắng hơn) bắt đầu bứt phá
3. **Giai đoạn nước rút** (85–100%): Odds ảnh hưởng mạnh đến tốc độ cơ bản

Mỗi frame được lưu vào `List<RaceFrame>` để animation phía UI đồng bộ theo.

**Classes phụ:**
- `RaceResult` — Kết quả cuộc đua (người thắng, thứ tự, frames)
- `RaceFrame` — Vị trí của tất cả ngựa tại một thời điểm
- `_SeededRaceRandom` — LCG random để kết quả tái hiện được

---

### `SoundService` (services/sound_service.dart)

Singleton service tạo âm thanh **procedurally** (không dùng file âm thanh bên ngoài) và phát qua `audioplayers`.

**Âm thanh được tạo:**

| Âm thanh | Hàm tạo | Mô tả |
|---|---|---|
| Click | `_makeClick()` | Tiếng click button |
| Countdown | `_makeCountdown()` | Âm đếm ngược |
| Race Start | `_makeRaceStart()` | Nhạc xuất phát (C–E–G–C thang âm) |
| Win | `_makeWin()` | Giai điệu thắng lên cao dần |
| Lose | `_makeLose()` | Âm xuống dần khi thua |
| Hoofbeat | `_makeHoofbeat()` | Tiếng vó ngựa (tone thấp + white noise) |
| Bet | `_makeBet()` | Xác nhận đặt cược |
| Coin | `_makeCoin()` | Tiếng coin khi đăng nhập |

**Kỹ thuật tạo âm thanh:**
- `_makeToneWithHarmonics(freq, duration, vol, harmonics)` — Tạo sóng âm với hoà âm tần số
- `_makeTone(freq, duration, vol)` — Sóng sine đơn
- `_makeNoise(duration, vol)` — White noise ngẫu nhiên
- `_envelope(i, n)` — Hàm ADSR đơn giản (fade-in 0.5%, fade-out từ 75%)
- `_encodeWav(samples)` — Encode `Float32List` thành WAV binary (44.1kHz, 16-bit mono)
- `_concat(arr)` — Ghép nhiều đoạn âm thanh

**Phát âm:**
- `playClick/Bet/Countdown/RaceStart/Win/Lose/Coin()` — Phát qua `_sfxPlayer`
- `playHoofbeat()` — Có rate limiting (120ms) để tránh chồng âm

---

### `StorageService` (services/storage_service.dart)

Service lưu trữ đơn giản (legacy, chức năng chính đã chuyển sang `AuthService`).

| Hàm | Mô tả |
|---|---|
| `loadBalance()` | Đọc số dư từ SharedPreferences |
| `saveBalance(balance)` | Lưu số dư |
| `loadRaceCount()` | Đọc số cuộc đua |
| `saveRaceCount(count)` | Lưu số cuộc đua |
| `resetGame()` | Reset về trạng thái ban đầu |

---

## 6. Các Màn Hình (Screens)

### `LoginScreen` — Đăng nhập
- Form nhập username + password
- Validate phía client, gọi `GameBloc.login()`
- Điều hướng sang `HomeScreen` khi thành công

### `RegisterScreen` — Đăng ký
- Form nhập username, displayName, password, xác nhận password
- Gọi `GameBloc.register()`, hiển thị lỗi nếu tên đã tồn tại

### `HomeScreen` — Màn hình chủ
- **Wallet card:** Hiển thị số dư (TweenAnimationBuilder đếm số mượt mà), số giải đã chơi
- **Menu:** Nút "Bắt Đầu Đua" → chuyển sang BettingScreen, nút Lịch Sử, Hướng dẫn
- **Animations:** Background gradient động (6s loop), particle system, star field (2 lớp), float animation
- `_StarFieldPainter` — CustomPainter vẽ các ngôi sao twinkling
- `_FloatingParticlePainter` — CustomPainter vẽ particle nổi
- Menu tài khoản: Profile, Reset game, Đăng xuất

### `BettingScreen` — Đặt cược
- Hiển thị 6 con ngựa với tỷ lệ cược
- `HorseBetCard` — Card cho từng ngựa, chọn mức cược (slider/nút)
- `BetslipPanel` — Panel tóm tắt phiếu cược, tổng tiền
- Nút "Bắt Đầu" → gọi `bloc.startRace()` → chuyển sang `RaceScreen`

### `RaceScreen` — Cuộc đua trực tiếp
- **Màn hình chính:** 6 làn đua, mỗi làn có `RunningHorseWidget`
- **Finish line:** Ô caro đen trắng + cờ FINISH nhấp nháy
- **Live leaderboard:** Top 4 ngựa theo vị trí thời gian thực
- **Progress bar:** Thanh tiến trình cuộc đua + đếm giây
- **Kết quả overlay:** Hiện ngay sau khi đua xong (fade + scale animation)
- **Shake effect:** Màn hình rung nhẹ theo nhịp vó ngựa
- **Stadium background:** `_StadiumBackgroundPainter` vẽ sân vận động
- **Scan lines:** `_ScanLinePainter` hiệu ứng màn hình cũ

**Controllers animation:**
- `_raceController` (10s) — Tiến trình chính của cuộc đua
- `_shakeController` (80ms) — Hiệu ứng rung màn hình
- `_atmosphereController` (3s loop) — Nền sân vận động
- `_flagController` (800ms loop) — Cờ finish nhấp nháy
- `_resultAnimController` (600ms) — Overlay kết quả
- `_scanLineController` (3s loop) — Scan line effect

### `ResultScreen` — Kết quả
- Hiện ngựa thắng, số tiền thắng/thua
- Danh sách thứ tự về đích tất cả ngựa
- Nút "Chơi tiếp" và "Về nhà"

### `HistoryScreen` — Lịch sử
- Danh sách tất cả cuộc đua trong phiên hiện tại
- Hiển thị: số giải, thứ tự về đích, tiền cược, kết quả thắng/thua

---

## 7. Các Widget Tùy Chỉnh

### `RunningHorseWidget` (widgets/running_horse.dart)
Widget hiển thị ngựa chạy theo tiến trình trong làn đua.

**Props:** `horse`, `trackWidth`, `progress` (0.0–1.0), `finishPosition`, `isWinner`

**Sub-widgets:**
- `_buildSpeedLines()` — 5 vệt tốc độ phía sau ngựa, opacity/độ dài thay đổi theo animation
- `_buildDustCloud()` — 6 hạt bụi bay ngẫu nhiên phía sau chân ngựa
- `_buildHorseBadge()` — Badge số thứ tự ngựa
- `_buildHorseName()` — Tên ngựa
- `_buildFinishMedal()` — Huy chương thứ hạng (1st/2nd/3rd/4th)

### `RunningHorsePainter` (CustomPainter)
Vẽ toàn bộ hình ngựa bằng Canvas API.

| Hàm vẽ | Mô tả |
|---|---|
| `paint(canvas, size)` | Hàm vẽ chính, điều phối gọi các hàm con |
| `_drawBody()` | Thân ngựa + yên + highlight + đường sườn |
| `_drawNeck()` | Cổ + đường gáy + highlight |
| `_drawHead()` | Đầu + tai + mõm + mắt + dây cương + mũi |
| `_drawMane()` | Bờm ngựa (14 sợi, sóng sin theo gallopPhase) |
| `_drawTail()` | Đuôi (4 sợi × 12 đoạn, sóng động) |
| `_drawBackLeftLeg()` | Chân sau trái (3 khớp: hông, gối, cổ chân) |
| `_drawBackRightLeg()` | Chân sau phải |
| `_drawFrontLeftLeg()` | Chân trước trái |
| `_drawFrontRightLeg()` | Chân trước phải |
| `_drawUpperLeg()` | Phần đùi/bắp chân |
| `_drawLowerLeg()` | Phần ống chân + gân |
| `_drawHoof()` | Móng ngựa |
| `_drawShadow()` | Bóng dưới chân ngựa |
| `_darken(color, amount)` | Làm tối màu |
| `_lighten(color, amount)` | Làm sáng màu |

**Kỹ thuật animation:** `gallopPhase` (0–2π, cập nhật liên tục) điều khiển góc xoay các khớp chân qua `math.sin()`, tạo chuyển động phi nước đại tự nhiên.

### `HorseBetCard` (widgets/horse_bet_card.dart)
Card chọn ngựa và nhập số tiền cược.

### `BetslipPanel` (widgets/betslip_panel.dart)
Panel hiển thị danh sách khoản cược hiện tại và tổng tiền.

---

## 8. Luồng Dữ Liệu (Data Flow)

```
SharedPreferences (local storage)
        ↑↓
    AuthService
        ↑↓
    GameBloc (ChangeNotifier)
        ↑↓ (Provider)
   ┌────┴────┐
Screens    Widgets
```

1. App khởi động → `GameBloc._init()` → `AuthService.getCurrentUser()` → load state
2. Đăng nhập → `GameBloc.login()` → `AuthService.login()` → cập nhật state → UI rebuild
3. Đặt cược → `GameBloc.addBet()` → cập nhật `GameState` → `notifyListeners()`
4. Đua → `GameBloc.startRace()` → `RaceSimulator.simulateRace()` → kết quả → `_saveToAuth()`
5. Mỗi thay đổi state → `notifyListeners()` → toàn bộ widget lắng nghe rebuild

---

## 9. Thiết Kế UI/UX

### Bảng màu chủ đạo
| Tên | Mã màu | Dùng cho |
|---|---|---|
| Deep Purple Dark | `#0f0c29` | Background chính |
| Navy | `#1a1a2e` | Card/surface |
| Gold | `#FFD700` | Màu chủ, accent, số tiền |
| Orange | `#FF8C00` | Gradient phụ |
| Red Accent | `#FF6600` | Nút chính |

### Kỹ thuật thiết kế
- **Dark Mode** hoàn toàn, nền gradient 3 màu tím đậm
- **Glassmorphism:** Card có `backdropFilter` blur, border semi-transparent
- **Gradient text:** `ShaderMask` + `LinearGradient` cho text vàng
- **Micro-animation:** Tất cả button, card đều có animation liên tục (repeat/reverse)
- **Haptic feedback:** `HapticFeedback.heavyImpact()` / `lightImpact()` trên các nút
- **Custom font:** Roboto (Material default), letter-spacing tùy chỉnh
- **Material 3:** `useMaterial3: true`, `ColorScheme.dark`

---

## 10. Tính Năng Nổi Bật

1. **Vẽ ngựa bằng thuần Canvas API** — Không dùng ảnh, toàn bộ hình ngựa được vẽ bằng Path + Bezier curves với ~30 hàm vẽ
2. **Âm thanh Procedural** — Tự tổng hợp WAV từ sóng sin, không cần file âm thanh ngoài
3. **Thuật toán đua có tỷ lệ** — Ngựa odds thấp (dễ thắng) có base speed cao hơn ở giai đoạn nước rút
4. **Frame-based animation sync** — Race engine tính trước toàn bộ frames, UI đọc theo `AnimationController.value`
5. **Seeded randomness** — Dùng LCG để kết quả mô phỏng ngựa và xáo trộn tên nhất quán theo seed
6. **Offline hoàn toàn** — Không cần internet, dữ liệu lưu SharedPreferences
7. **Multi-account** — Hỗ trợ nhiều tài khoản trên cùng thiết bị

---

## 11. Cấu Trúc Lưu Trữ (SharedPreferences)

```
users_db     → JSON string: { "username": { username, password(hash), displayName, balance, raceCount, createdAt } }
current_user → String: username của user đang đăng nhập
```

Mật khẩu được hash bằng polynomial rolling hash (`h = h * 31 + charCode`, modulo 31-bit).

---

## 12. Hướng Phát Triển Tiếp

- [ ] Thêm multiplayer (WebSocket)
- [ ] Backend API thay SharedPreferences
- [ ] Bảng xếp hạng toàn cầu
- [ ] Thêm loại cược (exacta, quinella)
- [ ] Push notification kết quả
- [ ] Thêm file âm thanh chất lượng cao thay procedural audio

---

*Báo cáo được tạo tự động từ source code dự án — 02/06/2026*
