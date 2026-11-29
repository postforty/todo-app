# 윈도우 할 일 관리 프로그램 (Todo App)

Next.js, SQLite, Tauri를 결합하여 제작한 가볍고 빠른 윈도우 데스크톱 할 일 관리 프로그램입니다.

---

## 📌 주요 기능
* **할 일 관리**: 새 할 일 등록, 완료 체크(취소선), 개별 삭제
* **보기 필터**: 전체 / 진행 중 / 완료됨 구분 및 완료 항목 일괄 정리
* **안전한 보관**: 외부 서버 없이 내 컴퓨터 내부 데이터베이스(SQLite / 로컬 저장소)에 영구 저장

---

## 🚀 실행 방법

### 1. 웹 브라우저에서 바로 실행하기
러스트(Rust) 설치 없이도 웹 화면과 모든 기능을 즉시 테스트할 수 있습니다.
```bash
npm run dev
```
* 실행 후 웹 브라우저에서 `http://localhost:3000`으로 접속합니다.

---

### 2. 윈도우 데스크톱 프로그램으로 실행하기
컴퓨터에 러스트 도구(Rust)가 설치되어 있다면 실제 윈도우 창으로 실행됩니다.
```bash
npm run tauri dev
```

---

### 3. 윈도우 설치 파일(`.exe`) 만들기
윈도우에 직접 설치할 수 있는 설치 파일(`.exe`)을 추출합니다.
```bash
npm run tauri build
```
* 생성이 완료되면 `src-tauri/target/release/bundle/nsis/` 폴더에 설치 파일이 저장됩니다.

---

## ⚙️ 데스크톱 빌드 전 필수 환경 준비
데스크톱 앱 실행(`tauri dev`) 및 설치 파일 생성(`tauri build`)을 진행하려면 아래 2가지 도구가 컴퓨터에 설치되어 있어야 합니다:
1. **윈도우 C++ 빌드 도구**: [Visual Studio Build Tools 다운로드](https://aka.ms/vs/17/release/vs_BuildTools.exe) ('C++를 사용한 데스크톱 개발' 선택)
2. **러스트 컴파일러**: [Rust 공식 웹사이트](https://rustup.rs/)에서 `rustup-init.exe` 설치
