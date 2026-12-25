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
- `platform.claude.com`: 쓰고 있지 않은 저장된 계정의 사용량을 읽을 때나 Zembil이 그 계정으로 전환하기 전에, 그 계정의 로그인 갱신

Zembil은 Claude Code가 쓰고 있는 로그인을 절대 갱신하지 않습니다. 그것은 Claude Code가 직접 합니다. Claude 계정이 꺼져 있으면 Zembil은 로그인을 읽지 않고 Anthropic에 아무것도 보내지 않습니다. [Claude 계정](/docs/claude-accounts/)을 참고하세요.

**미리보기 카드의 웹 페이지와 Markdown 파일**(**불러오기**를 클릭한 뒤에만). [미리보기 카드](/docs/preview-card/)에서 여는 HTML 파일이나 Markdown 파일은 저절로 인터넷에 접속할 수 없습니다. 파일이 인터넷에 있는 것을 참조하면 카드가 그 사실을 알려 주고, **불러오기**를 클릭하면 카드를 닫을 때까지 그 페이지만 필요한 것을 불러올 수 있습니다. Markdown 파일은 그림만 불러옵니다.

노치, 대시보드, 미리보기 카드의 다른 부분처럼 Zembil에서 보이는 나머지 모든 것은 Mac에서 만들어집니다.

## Zembil이 Mac에서 읽는 것

- **터미널에서 실행되는 것**: 화면에 보여 주고 탭이 무엇을 하는지 알기 위해, 텍스트, 실행 중인 명령, 그 폴더, 끝나는 시점을 읽습니다. Zembil은 이를 알려 주는 작은 자체 통합 기능과 함께 zsh를 시작합니다. 내 zsh 파일은 평소처럼 읽히며 바뀌지 않습니다. 이 중 어떤 것도 로그로 남지 않습니다. 디스크에는 다음에 열 때 탭을 복원하기 위해서만 기록됩니다. 아래의 ‘탭과 탭에 보이던 내용’을 참고하세요.
- **에이전트의 세션 파일**: [에이전트 대시보드](/docs/agents-dashboard/)를 위해, 대시보드가 화면에 있을 때만 읽습니다. Claude Code(`~/.claude/projects`), Codex(`~/.codex/sessions`), OpenCode(`~/.local/share/opencode`), Gemini CLI(`~/.gemini/tmp`), Cursor Agent(`~/.cursor/chats`)입니다. Zembil은 여기서 숫자만 가져옵니다. 토큰, 시간, 모델 이름, 세션 ID, 프로젝트 폴더입니다. 대화 텍스트는 건너뛰며, 절대 해독하거나 저장하거나 보여 주지 않습니다.
- **실행 중인 프로세스 목록**: 지금 실행 중인 에이전트 세션과, 탭의 명령이 쓰는 자원(CPU, 메모리)을 보여 주기 위해 읽습니다.
- **터미널에 나타나는 파일과 폴더**: 가리킬 때, 존재하는지와 어떤 종류인지, 그리고 <kbd>⌘</kbd><kbd>Y</kbd> 목록을 위해 마지막으로 바뀐 때와, 텍스트인지 다른 파일인지 구별하기 위해 최대 처음 8KB를 읽습니다. 파일의 나머지는 [미리보기 카드](/docs/preview-card/)에서 열 때만 읽으며, 웹 페이지나 Markdown 파일이면 그 파일이 쓰는 것도 읽습니다. 페이지의 폴더에 있는 파일이나 텍스트가 가리키는 그림입니다. [스마트 경로 및 링크](/docs/smart-paths/)를 참고하세요.
- **Claude 계정을 켠 경우**: 키체인에 있는 Claude Code의 로그인(Claude Code가 그곳에 보관한다면 `~/.claude/.credentials.json`)과 `~/.claude.json`에 있는 로그인된 계정을 읽습니다. 계정을 저장하고, 전환하거나 새로 로그인할 때 바꾸기 위해서입니다.

## Zembil이 보관하는 것

| 무엇 | 어디 |
|---|---|
| 설정 | `~/Library/Preferences/works.halil.zembil.plist` |
| **Zembil을 열 때 탭 복원**을 켠 경우(처음에는 켜져 있음): 탭, 그리고 Zembil을 종료한 뒤 다시 열 때까지는 탭에 보이던 텍스트. 자세한 내용은 아래에 있습니다 | `~/Library/Application Support/Zembil/Session` |
| 대시보드 색인: 각 에이전트 파일을 어디까지 읽었는지와 그 숫자. 텍스트는 절대 없음 | `~/Library/Application Support/Zembil/agents-index.plist` |
| Claude 계정을 켠 경우: 이름, 이메일 주소, Anthropic이 계정과 그 조직에 붙인 ID, 조직 이름, 요금제, 사용량 측정값, 각 로그인이 만료되는 때, 계정 순서. 새로 로그인한 뒤에는 그 전에 Claude Code에 있던 로그인의 짧은 단방향 표시도 남지만, 그것으로 로그인을 만들어 낼 수는 없습니다. 로그인은 절대 없음 | `~/Library/Application Support/Zembil/accounts.json` |
| Claude 계정을 켠 경우: 계정 기록(전환 시각, 이유, 비율). 로그인은 절대 없음 | `~/Library/Application Support/Zembil/accounts-history.json` |
| Claude 계정을 켠 경우: 저장된 계정의 로그인과, Zembil이 찾은 로그인 중 저장된 어느 계정에도 속하지 않는 것의 사본 | 로그인 키체인, `works.halil.zembil.accounts` 아래 로그인마다 항목 하나 |
| 메뉴 막대 문제를 찾기 위한 메뉴 막대 아이콘 클릭 기록: 시간, 화면상의 위치, Zembil이 내린 판단. 탭 제목, 경로, 계정, 입력한 텍스트는 절대 없음 | `~/Library/Logs/Zembil/menubar.log`, 최대 64KB와 이전 파일 하나 |
| 브라우저 같은 다른 앱에서 터미널로 드래그한 그림의 사본. 터미널의 프로그램이 그림을 열 수 있게 하기 위한 것입니다 | 임시 폴더의 `ghostty-paste`. 하루가 지난 사본은 다음에 그림을 드래그할 때 지워집니다 |
| 설치되기 전까지 다운로드된 업데이트 | `~/Library/Caches/works.halil.zembil` |
| Zembil의 두 번째 사본이 시작되지 않게 막는 빈 파일 | `~/Library/Application Support/Zembil/running.lock` |

macOS가 업데이트 확인을 위한 작은 웹 캐시를 `~/Library/HTTPStorages/works.halil.zembil`에 보관할 수도 있습니다. Zembil은 언제 시작했는지, 어떤 전역 키를 가져왔는지 같은 자기 자신에 대한 몇 줄을 macOS 시스템 로그에 남기지만, 셸에서 일어나는 일은 절대 남기지 않습니다.

### 탭과 탭에 보이던 내용

설정 → **일반**의 **Zembil을 열 때 탭 복원**은 처음에 켜져 있습니다. 켜져 있는 동안 Zembil은 `~/Library/Application Support/Zembil/Session`에 다음을 보관합니다.

- **탭**: 순서와 분할, 각 창의 폴더, 탭에 붙인 이름, Claude Code가 실행 중이던 창. Zembil은 바뀐 직후와 종료할 때 이를 기록합니다.
- **창에 보이던 내용**: Zembil을 종료할 때 각 창에 있던 텍스트. 색과, 위로 스크롤해 볼 수 있던 부분도 포함됩니다. 창마다 마지막 10,000줄(4MB)까지, 모두 합쳐 32MB까지입니다. vim 같은 전체 화면 프로그램의 화면은 빠집니다.

이 텍스트에는 암호나 키를 비롯해 명령이 출력한 것이라면 무엇이든 들어 있을 수 있습니다. 파일은 암호화되지 않지만 내 사용자 계정만 읽을 수 있고, 이 폴더는 Time Machine 백업에 들어가지 않습니다.

다음에 열 때 Zembil은 텍스트를 다시 보여 주고 이 파일들을 지웁니다. 탭 목록은 스위치가 켜져 있는 동안 남아 있습니다.

아무것도 보관하지 않으려면 스위치를 끄세요. Zembil이 탭과 텍스트를 바로 지웁니다. 명령이 실행 중일 때 종료하면 나오는 질문에도 같은 스위치가 있습니다.

Zembil이 보관하는 모든 것을 지우려면 [제거하기](/docs/uninstall/)를 참고하세요.

## 이 웹사이트

이 사이트에는 쿠키, 추적기, 웹 서체가 없으며, 다른 서버에서 아무것도 불러오지 않습니다. 사이트에 동영상이 있는 곳에서는 재생을 누를 때만 YouTube 플레이어를 `youtube-nocookie.com`에서 불러옵니다.
