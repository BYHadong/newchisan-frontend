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
| 2026-12-09 | Figma NewChiSan 전체 UI 반영 | 테마/토큰, 다가오는 일정, 예약 상세/생성, 게스트 초대, 굿즈대장, 마이페이지, 로그인/회원가입, 운영자 페이지 Flutter Web 구현 | - |
| 2026-12-15 | M3 Blush/Mauve 테마 & 임시 사용 4종 & 굿즈대장 4단계 동기화 | Figma 변수(`#FFF8FA`, `#FFE5F6`, `#5A1A4A`, `#8E3A78`), 로컬 사진 에셋 6종, `임시 사용` 목록/등록/날짜선택/완료, `굿즈대장` 4단계, 로그인/회원가입/마이페이지/운영자 레이아웃 반영 | - |
