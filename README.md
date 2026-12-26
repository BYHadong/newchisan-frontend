# 뉴치산 프론트엔드 (Flutter Web / Mobile Web)

뉴치산 통합관리 프로그램의 Flutter Web / Mobile Web 프론트엔드입니다. 반응형 UI(데스크톱 `NavigationRail` + 모바일 `BottomNavigationBar`), JWT 인증 및 자동 갱신, 브라우저 뒤로가기(`popstate`) 팝업 격리, 백엔드 REST API 연동을 제공합니다.

- **라이브 배포 URL (Cloudflare Pages)**: https://newchisan.pages.dev
- **연동 백엔드 API (Cloud Run Tokyo · `asia-northeast1`)**: https://newchisan-backend-62brlvqeqq-an.a.run.app/api

> 기존 서울 리전(`asia-northeast3`, `*-du.a.run.app`) Cloud Run 프론트엔드/백엔드 URL은 모두 폐기(삭제)되었습니다.

## 미리보기 (실제 앱 스크린샷)

| 로그인 (`1280×800`) | 일정 & 상세 분할 패널 (`1440×900`) | 모바일 일정 (`390×844`) |
| :---: | :---: | :---: |
| ![로그인](docs/screenshots/01_login.png) | ![일정 데스크톱](docs/screenshots/02_schedule_desktop.png) | ![일정 모바일](docs/screenshots/03_schedule_mobile.png) |

| 비회원 게스트 초대 (`430×900`) | 굿즈대장 (`1280×800`) | 임시 사용 (`1280×800`) | 관리자 (`1280×800`) |
| :---: | :---: | :---: | :---: |
| ![게스트 초대](docs/screenshots/04_guest_invite.png) | ![굿즈대장](docs/screenshots/05_goods_ledger.png) | ![임시 사용](docs/screenshots/06_temp_use.png) | ![관리자](docs/screenshots/07_admin_users.png) |

## 기술 스택 및 주요 패키지

- **Flutter / Dart** (`sdk: ^3.12.0`, Web & Mobile Web 반응형, `NanumGothic` 번들 폰트)
- **`go_router ^17.5.0`**: 선언적 라우팅, 인증 가드(`redirect`), 비회원 초대 딥링크(`/invite/:token`) 공개 접근
- **`flutter_riverpod ^3.4.3`**: 전역 상태 관리 (`currentUserProvider`, `roleProvider` 등)
- **`dio ^5.11.1`**: HTTP 클라이언트, JWT Bearer 토큰 자동 주입 및 `401` 응답 시 Refresh 재발급 후 재시도
- **`table_calendar ^3.3.0`**: 월간/일간 예약 및 임시 사용 캘린더 UI
- **`image_picker ^1.2.4`**, **`shared_preferences ^2.5.6`**, **`intl ^0.20.3`**
- **호스팅 & 배포**: Cloudflare Pages (`newchisan.pages.dev`), `web/_redirects` (`/* /index.html 200` SPA 라우팅), `cloudflare/wrangler-action@v3`

## 폴더 구조 (`lib/`)

```text
lib/
├── core/
│   └── api_client.dart           # Dio API 클라이언트, JWT 자동 갱신, HTTP 429 한글 안내 및 DRF 에러 파싱
├── models/
│   └── models.dart               # User, Reservation, Participant, InviteDetails, GoodsItem, TempUseItem
├── repositories/
│   └── app_repositories.dart     # Auth, Reservation, Goods, TempUse, Admin, Upload 리포지토리
├── router/
│   └── app_router.dart           # GoRouter 설정 및 권한/인증 리다이렉트 가드
├── screens/
│   ├── admin_screen.dart         # 관리자 회원 등급 관리 화면
│   ├── auth_screens.dart         # 로그인 / 회원가입 화면
│   ├── goods_ledger_screen.dart  # 물품 장부 목록, 등록, @멘션 수령자, 사진 인증
│   ├── guest_invite_screen.dart  # 비회원 게스트 초대 딥링크 참여/취소 화면
│   ├── my_page_screen.dart       # 마이페이지 (내 정보 및 로그아웃)
│   ├── reservation_create_screen.dart  # 예약 생성 및 수정 화면
│   ├── reservation_detail_screen.dart  # 예약 상세, 모집 마감 토글, 초대 링크 관리
│   ├── schedule_screen.dart      # 메인 캘린더 및 일정 목록 화면
│   └── temp_use_screen.dart      # 임시 사용 목록, 캘린더, 자동 상태 배지, 복합 필터
├── state/
│   └── app_state.dart            # Riverpod 상태 프로바이더 및 컨트롤러
├── theme/
│   └── app_theme.dart            # Figma 디자인 토큰 기반 테마
├── widgets/
│   ├── app_shell.dart            # 반응형 앱 셸 (NavigationRail / BottomNavigationBar)
│   ├── responsive_dialog.dart    # 데스크톱/모바일 반응형 다이얼로그 공통 컨테이너
│   ├── web_dialog_helper*.dart   # 웹 뒤로가기(popstate) 팝업 격리 헬퍼
│   └── reservation_detail_panel.dart
└── main.dart
```

## 라우트 및 화면 가이드

| 경로 | 화면 | 접근 권한 |
| :--- | :--- | :--- |
| `/login`, `/signup` | 로그인 / 회원가입 | 비로그인 공개 |
| `/invite/:token` | 비회원 게스트 초대 참여 및 PIN 취소 | 비로그인 공개 (`AllowAny`) |
| `/` | 메인 일정 캘린더 (`ScheduleScreen`) | 로그인 필요 |
| `/reservations/new` | 예약 생성 / 수정 (`?edit=`, `?date=`) | 로그인 필요 (`MEMBERSHIP` / `ADMIN` 생성) |
| `/reservations/:id` | 예약 상세 | 로그인 필요 |
| `/goods`, `/goods/new`, `/goods/:id/verify`, `/goods/:id/complete` | 굿즈대장(물품 장부) 관리 | 로그인 필요 |
| `/temp-use`, `/temp-use/new`, `/temp-use/:id/complete` | 임시 사용 관리 | 로그인 필요 |
| `/me` | 마이페이지 | 로그인 필요 |
| `/admin` | 운영자 콘솔 (회원 등급 관리) | `ADMIN` 전용 |

## API 연동 설정 (`--dart-define`)

- `REQUIRE_AUTH_ON_START`: `true` 설정 시 앱 시작 시 로그인 가드 강제 (프로덕션 배포 기본값)
- `ENABLE_REMOTE_API`: `true` 설정 시 실제 백엔드 API 호출, 미설정/`false` 시 로컬 폴백
- `API_BASE_URL`: 백엔드 API 기본 URL (로컬: `http://localhost:8000/api`)

```powershell
# 개발 서버 실행 (Chrome, 포트 8080)
flutter run -d chrome --web-port=8080 `
  --dart-define=REQUIRE_AUTH_ON_START=true `
  --dart-define=ENABLE_REMOTE_API=true `
  --dart-define=API_BASE_URL=http://localhost:8000/api
```

## 정적 분석, 테스트 및 프로덕션 웹 빌드

```powershell
# 정적 분석
flutter analyze --no-fatal-infos --no-fatal-warnings

# 위젯 및 유닛 테스트 (63/63 통과)
flutter test

# 프로덕션 웹 빌드 (build/web/_redirects 포함)
flutter build web --release `
  --dart-define=REQUIRE_AUTH_ON_START=true `
  --dart-define=ENABLE_REMOTE_API=true `
  --dart-define=API_BASE_URL=http://localhost:8000/api
```

## CI/CD 배포 (GitHub Actions → Cloudflare Pages)

`main` 브랜치에 푸시하면 `.github/workflows/deploy.yml`이 다음 단계를 자동 수행합니다.
1. `flutter pub get` → `flutter analyze --no-fatal-infos --no-fatal-warnings` → `flutter test`
2. `flutter build web --release` (`API_BASE_URL`, `ENABLE_REMOTE_API=true`, `REQUIRE_AUTH_ON_START=true`)
3. `cloudflare/wrangler-action@v3`로 `build/web`을 Cloudflare Pages (`newchisan`, `production_branch: main`)에 배포 (`CLOUDFLARE_API_TOKEN`, `CLOUDFLARE_ACCOUNT_ID`)
4. SPA 라우팅은 `web/_redirects` (`/* /index.html 200`)로 처리되며, 백엔드 속도 제한(`HTTP 429`)은 `lib/core/api_client.dart`에서 한글 안내 메시지로 변환됩니다.

---

# Figma 디자인 동기화 및 PR 워크플로우

- **Figma URL**: https://www.figma.com/design/dfkWb4TBeNjCdsbbKbxeXz/NewChiSan?node-id=0-1&t=usFPpnjoyRNZ9xAM-1
- **File Key**: `dfkWb4TBeNjCdsbbKbxeXz`

1. Figma(`NewChiSan`) 수정 후 `Ctrl + Alt + S`로 버전 스냅샷 저장
2. `figma` 브랜치에 코드 반영 후 커밋·푸시
3. `figma` → `main` PR 리뷰 및 머지 (`gh pr create --base main --head figma`)
