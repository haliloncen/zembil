---
title: 개인정보 보호
description: Zembil이 읽는 것, 보관하는 것, Mac 밖으로 나가는 것.
section: help
order: 1
---

Zembil은 터미널이므로 입력하는 내용과 명령이 출력하는 내용을 봅니다. 그 내용은 Mac에 머뭅니다. 이 페이지에는 Zembil이 읽고, 보관하고, 보내는 모든 것이 정리되어 있습니다.

## 추적하지 않습니다

Zembil에는 분석, 원격 측정, 충돌 보고서 업로드, 광고, 회원 가입이 없습니다. 사용 방식을 세지 않으며, 터미널에서 일어나는 일을 어디에도 보내지 않습니다.

## 특별한 권한이 필요 없습니다

Zembil은 손쉬운 사용, 입력 모니터링, 화면 기록 권한을 요청하지 않습니다. [전역 키](/docs/global-key/)는 이런 권한 없이 동작합니다.

Zembil에서 실행하는 명령은 Zembil의 일부로 실행됩니다. 그래서 명령이 데스크탑, 문서, 다운로드 폴더, 네트워크나 이동식 디스크, 로컬 네트워크, 카메라, 마이크, 다른 앱에 접근하려고 하면 macOS가 Zembil의 이름으로 물어봅니다. 예: "터미널에서 실행한 명령이 데스크탑 폴더에 접근하려고 합니다." 그곳에서 허용한 것은 Zembil에서 실행하는 명령들에 적용됩니다.

## 네트워크로 나가는 것

딱 세 가지이며, 뒤의 두 가지는 직접 선택한 경우에만 해당됩니다.

**업데이트.** Zembil은 하루에 한 번 `zembil.halil.works`에 더 새로운 버전이 있는지 묻습니다. 이 요청은 서버에 지금 쓰는 Zembil 버전을 알려 줍니다. 업데이트 도구(Sparkle)가 보낼 수 있는 선택적 시스템 프로필은 꺼져 있습니다. 새 버전은 GitHub의 Zembil 릴리스에서 다운로드되며, Zembil은 풀기 전에 서명을 확인합니다. 업데이트를 직접 설치하도록 고를 수도 있습니다. [업데이트](/docs/updates/)를 참고하세요.

**Claude 계정**(설정 → **Claude 계정**에서 켠 경우에만). 이때 Zembil은 저장된 각 계정 자체의 로그인으로 Anthropic에 묻습니다.

- `api.anthropic.com`: 각 계정의 사용량 한도와 요금제
- `platform.claude.com`: 쓰고 있지 않은 저장된 계정의 사용량을 읽거나 그 계정으로 전환할 때, 그 계정의 로그인 갱신

Zembil은 Claude Code가 쓰고 있는 로그인을 절대 갱신하지 않습니다. 그것은 Claude Code가 직접 합니다. Claude 계정이 꺼져 있으면 Zembil은 로그인을 읽지 않고 Anthropic에 아무것도 보내지 않습니다. [Claude 계정](/docs/claude-accounts/)을 참고하세요.

**미리보기 카드의 웹 페이지**(**불러오기**를 클릭한 뒤에만). [미리보기 카드](/docs/preview-card/)에서 여는 HTML 파일은 저절로 인터넷에 접속할 수 없습니다. 페이지가 인터넷에 있는 것을 참조하면 카드가 그 사실을 알려 주고, **불러오기**를 클릭하면 카드를 닫을 때까지 그 페이지만 필요한 것을 불러올 수 있습니다.

노치, 대시보드, 미리보기 카드의 다른 부분처럼 Zembil에서 보이는 나머지 모든 것은 Mac에서 만들어집니다.

## Zembil이 Mac에서 읽는 것

- **터미널에서 실행되는 것**: 화면에 보여 주고 탭이 무엇을 하는지 알기 위해, 텍스트, 실행 중인 명령, 그 폴더, 끝나는 시점을 읽습니다. Zembil은 이를 알려 주는 작은 자체 통합 기능과 함께 zsh를 시작합니다. 내 zsh 파일은 평소처럼 읽히며 바뀌지 않습니다. 이 중 어떤 것도 디스크에 기록되거나 로그로 남지 않습니다.
- **에이전트의 세션 파일**: [에이전트 대시보드](/docs/agents-dashboard/)를 위해, 대시보드가 화면에 있을 때만 읽습니다. Claude Code(`~/.claude/projects`), Codex(`~/.codex/sessions`), OpenCode(`~/.local/share/opencode`), Gemini CLI(`~/.gemini/tmp`), Cursor Agent(`~/.cursor/chats`)입니다. Zembil은 여기서 숫자만 가져옵니다. 토큰, 시간, 모델 이름, 세션 ID, 프로젝트 폴더입니다. 대화 텍스트는 건너뛰며, 절대 해독하거나 저장하거나 보여 주지 않습니다.
- **실행 중인 프로세스 목록**: 지금 실행 중인 에이전트 세션과, 탭의 명령이 쓰는 자원(CPU, 메모리)을 보여 주기 위해 읽습니다.
- **터미널에 나타나는 파일과 폴더**: 가리킬 때, 존재하는지와 어떤 종류인지, 그리고 <kbd>⌘</kbd><kbd>Y</kbd> 목록을 위해 마지막으로 바뀐 때를 읽습니다. 파일 내용은 [미리보기 카드](/docs/preview-card/)에서 열 때만 읽습니다. [스마트 경로 및 링크](/docs/smart-paths/)를 참고하세요.
- **Claude 계정을 켠 경우**: 키체인에 있는 Claude Code의 로그인(Claude Code가 그곳에 보관한다면 `~/.claude/.credentials.json`)과 `~/.claude.json`에 있는 로그인된 계정을 읽습니다. 계정을 저장하고, 전환할 때 바꾸기 위해서입니다.

## Zembil이 보관하는 것

| 무엇 | 어디 |
|---|---|
| 설정 | `~/Library/Preferences/works.halil.zembil.plist` |
| 대시보드 색인: 각 에이전트 파일을 어디까지 읽었는지와 그 숫자. 텍스트는 절대 없음 | `~/Library/Application Support/Zembil/agents-index.plist` |
| Claude 계정을 켠 경우: 이름, 이메일 주소, 요금제, 사용량 측정값, 계정 순서. 로그인은 절대 없음 | `~/Library/Application Support/Zembil/accounts.json` |
| Claude 계정을 켠 경우: 계정 기록(전환 시각, 이유, 비율). 로그인은 절대 없음 | `~/Library/Application Support/Zembil/accounts-history.json` |
| Claude 계정을 켠 경우: 저장된 계정의 로그인 | 로그인 키체인, `works.halil.zembil.accounts` 아래 계정마다 항목 하나 |
| 메뉴 막대 문제를 찾기 위한 메뉴 막대 아이콘 클릭 기록: 시간, 화면상의 위치, Zembil이 내린 판단. 탭 제목, 경로, 계정, 입력한 텍스트는 절대 없음 | `~/Library/Logs/Zembil/menubar.log`, 최대 64KB와 이전 파일 하나 |
| 설치되기 전까지 다운로드된 업데이트 | `~/Library/Caches/works.halil.zembil` |
| Zembil의 두 번째 사본이 시작되지 않게 막는 빈 파일 | `~/Library/Application Support/Zembil/running.lock` |

macOS가 업데이트 확인을 위한 작은 웹 캐시를 `~/Library/HTTPStorages/works.halil.zembil`에 보관할 수도 있습니다. Zembil은 언제 시작했는지, 어떤 전역 키를 가져왔는지 같은 자기 자신에 대한 몇 줄을 macOS 시스템 로그에 남기지만, 셸에서 일어나는 일은 절대 남기지 않습니다.

이 모든 것을 지우려면 [제거하기](/docs/uninstall/)를 참고하세요.

## 이 웹사이트

이 사이트에는 쿠키, 추적기, 웹 서체가 없으며, 다른 서버에서 아무것도 불러오지 않습니다. 사이트에 동영상이 있는 곳에서는 재생을 누를 때만 YouTube 플레이어를 `youtube-nocookie.com`에서 불러옵니다.
