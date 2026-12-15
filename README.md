# 뉴치산 프론트엔드 (Flutter Web / Mobile Web)

뉴치산 통합관리 프로그램의 Flutter Web / Mobile Web 프론트엔드입니다. 반응형 UI(데스크톱 사이드바 + 모바일 바텀 내비게이션), JWT 인증, 백엔드 REST API 연동 및 오프라인/테스트 폴백 모드를 지원합니다.

## 기술 스택 및 주요 패키지
- **Flutter / Dart** (Web & Mobile Web 반응형)
- **`go_router`**: 선언적 라우팅, 인증 가드(`redirect`), 비회원 초대 딥링크(`/invite/:token`) 공개 접근
- **`flutter_riverpod`**: 전역 상태 관리 (`currentUserProvider`, `roleProvider` 등)
- **`dio`**: HTTP 클라이언트, JWT Bearer 토큰 자동 주입 및 `401` 응답 시 Refresh 토큰 재발급 후 재시도
- **`table_calendar`**: 월간/일간 예약 캘린더 UI

## 폴더 구조 (`lib/`)
```text
lib/
├── core/
│   └── api_client.dart           # Dio 기반 API 클라이언트, JWT 갱신, DRF 에러 파싱
├── models/
│   └── models.dart               # User, Reservation, Participant, InviteDetails, GoodsItem, TempUseItem
├── repositories/
│   └── app_repositories.dart     # Auth, Reservation, Goods, TempUse, Admin 리포지토리
├── router/
│   └── app_router.dart           # GoRouter 설정 및 권한/인증 리다이렉트 가드
├── screens/
│   ├── admin_screen.dart         # 관리자 회원 등급 관리 화면
│   ├── auth_screens.dart         # 로그인 / 회원가입 화면
│   ├── goods_ledger_screen.dart  # 물품 장부 목록, 등록, 확인, 완료 화면
│   ├── guest_invite_screen.dart  # 비회원 게스트 초대 딥링크 참여 화면
│   ├── my_page_screen.dart       # 마이페이지 (내 정보 및 로그아웃)
│   ├── reservation_create_screen.dart  # 예약 생성 및 수정 화면
│   ├── reservation_detail_screen.dart  # 예약 상세 및 참여자/초대 링크 관리
│   ├── schedule_screen.dart      # 메인 캘린더 및 일정 목록 화면
│   └── temp_use_screen.dart      # 임시 사용 목록, 등록, 완료 화면
├── state/
│   └── app_state.dart            # Riverpod 상태 프로바이더 및 컨트롤러
├── theme/
│   └── app_theme.dart            # Figma 디자인 토큰 기반 테마
├── widgets/
│   ├── app_shell.dart            # 반응형 앱 셸 (NavigationRail / BottomNavigationBar)
│   └── reservation_detail_panel.dart
└── main.dart
```

## 라우트 및 화면 가이드
| 경로 | 화면 | 접근 권한 |
| :--- | :--- | :--- |
| `/login`, `/signup` | 로그인 / 회원가입 | 비로그인 공개 |
| `/invite/:token` | 비회원 게스트 초대 참여 | 비로그인 공개 (`AllowAny`) |
| `/` | 메인 일정 캘린더 (`ScheduleScreen`) | 로그인 필요 |
| `/reservations/new` | 예약 생성 / 수정 (`?edit=`, `?date=`) | 로그인 필요 (`MEMBERSHIP` / `ADMIN` 생성) |
| `/reservations/:id` | 예약 상세 | 로그인 필요 |
| `/goods`, `/goods/new`, `/goods/:id/verify`, `/goods/:id/complete` | 물품 장부 관리 | 로그인 필요 |
| `/temp-use`, `/temp-use/new`, `/temp-use/:id/complete` | 임시 사용 관리 | 로그인 필요 |
| `/me` | 마이페이지 | 로그인 필요 |
| `/admin` | 관리자 회원 등급 관리 | `ADMIN` 전용 |

## API 연동 설정 (`--dart-define`)
`lib/core/api_client.dart`는 컴파일 타임 환경 변수를 통해 원격 API 연동 여부를 제어합니다.
- `API_BASE_URL`: 백엔드 API 기본 URL (예: `http://127.0.0.1:8000/api`)
- `ENABLE_REMOTE_API`: `true` 설정 시 실제 백엔드 API 호출, 미설정/false 시 로컬 더미/테스트 폴백 모드 동작

```powershell
# 개발 서버 실행 (Chrome, 포트 8080)
flutter run -d chrome --web-port=8080 --dart-define=API_BASE_URL=http://127.0.0.1:8000/api --dart-define=ENABLE_REMOTE_API=true
```

## 정적 분석, 테스트 및 웹 빌드
```powershell
# 정적 분석
flutter analyze

# 위젯 테스트 (7개 테스트)
flutter test

# 프로덕션 웹 빌드
flutter build web --dart-define=API_BASE_URL=http://127.0.0.1:8000/api --dart-define=ENABLE_REMOTE_API=true
```

---

# Figma 디자인 동기화 및 PR 워크플로우

## Figma 프로젝트 정보
- **Figma URL**: https://www.figma.com/design/dfkWb4TBeNjCdsbbKbxeXz/NewChiSan?node-id=0-1&t=usFPpnjoyRNZ9xAM-1
- **File Key**: `dfkWb4TBeNjCdsbbKbxeXz`
- **기본 Node ID**: `0:1`

## 버전 관리 및 PR 흐름 (`figma` → `main`)
1. **Figma 수정 및 버전 저장**: Figma(`NewChiSan`)에서 디자인 수정 후 `Ctrl + Alt + S`로 Version History 스냅샷을 저장합니다. (예: `v0.2 캘린더 UI 개선`)
2. **코드 반영 (`figma` 브랜치)**: `figma` 브랜치에서 Antigravity Figma 플러그인으로 변경된 화면/토큰을 읽어 Flutter 코드(`lib/`)에 반영합니다.
3. **커밋 및 푸시**: `figma` 브랜치에 변경 사항을 커밋하고 `origin/figma`로 푸시합니다.
4. **PR 생성 및 머지**: `figma` → `main` 방향으로 GitHub PR을 생성해 diff를 리뷰한 뒤 머지합니다.
   ```powershell
   gh pr create --base main --head figma
   ```

## 동기화 이력
| 날짜 | Figma 버전명 | 주요 변경 사항 | PR |
| :--- | :--- | :--- | :--- |
| 2026-12-07 | 초기 연동 | `figma` 브랜치 및 PR 워크플로우 구성 | - |
| 2026-12-16 | `NewChiSan` 풀스택 연동 | JWT 인증, GoRouter 가드, API 리포지토리 및 전 화면 실데이터 연동 완료 | - |
