---
name: tauri-windows-icon
description: >-
  Checklist and zero-dependency Windows PowerShell automation for applying an existing icon
  (.ico, .png, or .svg) — or generating a new app icon when none is provided — consistently
  across Tauri v2 Windows apps, NSIS/MSI installers, uninstaller, optional installer
  banners/sidebars, and optional system tray icons.
  Use when configuring Tauri Windows app icons, syncing favicon.ico with desktop builds,
  creating a new app icon, or branding Windows installers.
---

# Tauri Windows Icon Checklist

준비된 아이콘 파일(`.ico`, `.png`, `.svg`)을 적용하거나, 아이콘이 없을 경우 즉석에서 새 아이콘을 생성해 웹 화면과 윈도우 데스크톱 앱·설치 파일(`.exe`, `.msi`)에 누락 없이 반영하는 절차입니다.

---

## Step 1. 입력 아이콘 확인 및 Tauri 아이콘 세트 생성

Tauri는 웹용 `favicon.ico`(`public/favicon.ico`, `src/app/favicon.ico`)를 직접 읽지 않으므로, 입력 형식에 맞게 `src-tauri/icons/`를 먼저 갱신한다.

- **Case A — 정사각형 `.png` 또는 `.svg`가 있는 경우**
  ```bash
  npm run tauri icon <원본_경로>
  ```
- **Case B — `.ico` 파일(`favicon.ico` 등)만 준비된 경우**
  - `npm run tauri icon`은 `.ico` 입력을 직접 받지 못하므로, 동봉된 PowerShell 스크립트([prepare_windows_icons.ps1](./scripts/prepare_windows_icons.ps1))로 `.ico` 안의 최고 해상도(256×256) PNG를 추출한 뒤 아이콘 세트를 생성한다. (윈도우 기본 내장 기능만 사용하며 Python 불필요)
  ```powershell
  powershell -ExecutionPolicy Bypass -File .agents/skills/tauri-windows-icon/scripts/prepare_windows_icons.ps1 -SourceIcon public/favicon.ico -ExtractPngOut app-icon.png
  npm run tauri icon app-icon.png
  ```
  - 사용자가 제공한 원본 `.ico` 자체를 그대로 유지해야 한다면, 생성 후 `src-tauri/icons/icon.ico`를 원본 `.ico`로 덮어쓴다.
- **Case C — 준비된 아이콘 이미지가 없는 경우 (멀티모달 시안 제공 + HITL 선택·수정)**
  - **안전 조건**: 기존에 사용자가 준비한 커스텀 아이콘(`app-icon.png`, `favicon.ico` 등)이 없을 때, 또는 사용자가 새 아이콘 제작을 명시적으로 요청했을 때만 실행한다. (승인 전 기존 커스텀 아이콘을 임의로 덮어쓰지 않는다.)
  - **시안 2~3개 생성 (배경 없음 + 풀블리드 규칙)**:
    - `README.md`, `package.json`, `tauri.conf.json`에서 앱 이름과 주제를 파악해 서로 다른 스타일의 **시안 2~3개**를 생성한다.
    - **필수 이미지 규격**: **배경이 전혀 없는 투명 배경(transparent PNG)** 이어야 하며, 바깥 여백 없이 **아이콘 자체가 1:1 정사각형 캔버스를 끝까지 가득 채우는(full-bleed) 형태**로 제작한다.
    - **방법 1 (이미지 생성 도구 사용 가능 시)**: `image-generator` 등으로 시안 2~3개를 임시 경로에 생성한 뒤, 동봉 스크립트로 바깥 단색 배경·빈 여백을 자동 제거하고 1024×1024 캔버스를 가득 채우도록 정규화한다:
      ```powershell
      powershell -ExecutionPolicy Bypass -File .agents/skills/tauri-windows-icon/scripts/prepare_windows_icons.ps1 -SourceIcon <시안_경로.png> -MakeTransparentFullBleed
      ```
    - **방법 2 (이미지 생성 도구 미지원 시)**: `npm run tauri icon`이 `.svg`를 직접 지원하므로, 배경 사각형 없이 `viewBox` 끝까지 가득 차는 기하학 벡터 아이콘(`.svg`) 시안 2~3개를 작성한다.
  - **시안 선택 및 수정 요청(HITL)**:
    - 생성한 시안 이미지들을 사용자에게 한눈에 보여 준 뒤 `ask_question`으로 선택지를 제공한다:
      - `시안 1로 적용` / `시안 2로 적용` / `시안 3으로 적용`
      - `수정 후 다시 생성`
    - 사용자가 `수정 후 다시 생성`(또는 직접 입력한 수정 요청)을 고르면, 추가 질문으로 원하는 변경 방향(색상/톤, 심볼/모양, 스타일 등)을 확인해 시안을 다시 생성하고 다시 선택받는다.
  - **최종 확정 후 반영 및 역동기화**:
    - 사용자가 확정한 시안을 `app-icon.png`(또는 `app-icon.svg`)로 저장하고 `npm run tauri icon`을 실행한다.
    - 새로 생성된 `src-tauri/icons/icon.ico`를 `public/favicon.ico`(및 프로젝트에 `src/app/favicon.ico`가 있다면 함께)로 복사해 웹과 데스크톱 아이콘을 일치시킨다.

---

## Step 2. 필수 적용 항목 (아이콘 누락 방지)

1. **웹 ↔ 데스크톱 `.ico` 파일 일치 확인**
   - `public/favicon.ico`, `src/app/favicon.ico`(사용 중인 경우), `src-tauri/icons/icon.ico`가 모두 같은 파일(16×16~256×256 다중 해상도 포함)인지 확인한다.
2. **실행 파일·창·작업표시줄 아이콘 (`src-tauri/tauri.conf.json`)**
   - `bundle.icon` 배열에 `"icons/icon.ico"`, `"icons/32x32.png"`, `"icons/128x128.png"`, `"icons/128x128@2x.png"` 포함 확인.
3. **NSIS 설치 파일 및 제거 파일 자체 아이콘 (`bundle.windows.nsis`)**
   - 아래 두 키가 **반드시 명시**되어 있어야 한다. (생략하면 `bundle.icon`을 대신 쓰지 않고 기본 NSIS 아이콘이 적용됨)
   ```json
   "windows": {
     "nsis": {
       "installerIcon": "icons/icon.ico",
       "uninstallerIcon": "icons/icon.ico"
     }
   }
   ```

---

## Step 3. 조건부 / 선택 적용 항목 (HITL 사용자 확인)

- **이미 적용된 항목 확인**: 프로젝트(`tauri.conf.json`)에 아래 항목이 이미 설정되어 있다면 묻지 않고 새 아이콘에 맞춰 함께 갱신한다.
- **미적용 항목은 사용자에게 먼저 질문(HITL)**: 사용자가 사전에 명시하지 않았고 현재 미적용 상태라면, `ask_question`(복수 선택) 등으로 아래 항목 중 적용할 것을 직접 선택받은 뒤 승인된 항목만 구현한다.
  - `[ ]` **시스템 트레이 아이콘 추가**: 윈도우 오른쪽 아래 트레이 상주 아이콘 및 열기/종료 메뉴
  - `[ ]` **설치·제거 창 내부 배너/사이드바 이미지 적용**: NSIS·MSI 설치 마법사 화면 브랜딩(`.bmp`)

### A. 시스템 트레이 아이콘 (트레이 기능 사용 시)
1. `src-tauri/Cargo.toml`의 `tauri` 의존성에 `"tray-icon"` feature 추가:
   ```toml
   tauri = { version = "...", features = ["tray-icon"] }
   ```
2. `src-tauri/tauri.conf.json`의 `app.trayIcon` 설정 (실행 파일 비대화를 막기 위해 `icons/32x32.png` 같은 소형 이미지 권장):
   ```json
   "trayIcon": {
     "iconPath": "icons/32x32.png",
     "tooltip": "<앱 이름>",
     "showMenuOnLeftClick": false
   }
   ```
3. `src-tauri/src/lib.rs`의 `.setup()`에서 `app.tray_by_id("main")`으로 좌클릭 창 열기 및 우클릭 메뉴(열기/종료) 연결.

### B. 설치 창 내부 배너·사이드바 이미지 (설치 UI 브랜딩 시)
1. 24비트 RGB `.bmp` 이미지 5종 생성 (Python 없이 Windows 기본 PowerShell로 동작):
   ```powershell
   powershell -ExecutionPolicy Bypass -File .agents/skills/tauri-windows-icon/scripts/prepare_windows_icons.ps1 -SourceIcon src-tauri/icons/icon.png -OutDir src-tauri/icons -GenerateInstallerBmps
   ```
2. `src-tauri/tauri.conf.json`의 `bundle.windows`에 연결:
   - **NSIS (`bundle.windows.nsis`)**:
     - `"headerImage": "icons/nsis-header.bmp"` (150×57)
     - `"sidebarImage": "icons/nsis-sidebar.bmp"` (164×314)
     - `"uninstallerHeaderImage": "icons/nsis-uninstaller-header.bmp"` (150×57)
   - **MSI / WiX (`bundle.windows.wix`)**:
     - `"bannerPath": "icons/wix-banner.bmp"` (493×58)
     - `"dialogImagePath": "icons/wix-dialog.bmp"` (493×312)

---

## Step 4. 빌드 및 최종 검증

1. `npm run tauri build` 실행이 오류 없이 완료되는지 확인한다.
2. 생성된 설치 스크립트에 경로가 빈 값(`""`) 없이 반영되었는지 확인한다:
   - `src-tauri/target/release/nsis/x64/installer.nsi`의 `INSTALLERICON`, `UNINSTALLERICON` (및 선택 적용 시 `HEADERIMAGE`, `SIDEBARIMAGE`, `UNINSTALLERHEADERIMAGE`)
   - 선택 적용 시 `src-tauri/target/release/wix/x64/main.wxs`의 `WixUIBannerBmp`, `WixUIDialogBmp`
3. 빌드된 `src-tauri/target/release/app.exe` 및 `bundle/nsis/*-setup.exe`의 연결 아이콘을 추출해 의도한 아이콘과 일치하는지 확인한다.
