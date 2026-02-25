# 이론 3교시 — MCP & GitHub Models + 실습 아키텍처

---

## 이론 3교시 (슬라이드 31–44)

---

### [31] 팀에 Copilot을 도입할 때 핵심 포인트

**🤝 팀 흐름 먼저 개선하기**
- **개인 생산성**보다 **팀 전체의 작업 흐름**을 먼저 개선하는 것이 효과적입니다
- 예: 혼자 빨리 코딩하는 것보다, 팀 전체 PR 리뷰 속도를 높이는 게 중요

**📋 팀 표준 문서 함께 만들기**
- PR 템플릿, 리뷰 체크리스트, 코딩 가이드라인을 팀원들과 함께 만드세요
- 예: PR에 반드시 포함할 항목을 체크리스트로 만들어 공유

**✅ AI 코드를 팀이 검증하기**
- "AI가 만든 코드"가 아니라 "팀이 검증한 코드"로 만들어야 합니다
- 예: AI 코드도 일반 코드와 동일한 리뷰 프로세스를 거치도록 규칙화

---

### [32] 오늘 실습이 팀에 주는 가치

**😩 지금은 이렇게 합니다 (Before)**
- 리뷰어가 Jira에서 요구사항을 직접 확인합니다
- GitHub에서 PR의 변경 코드를 하나하나 읽습니다
- 머릿속으로 "이 코드가 요구사항을 만족하는가?" 판단합니다
- 시간이 오래 걸리고, 실수할 수 있습니다

**🚀 도구를 만들면 (After)**
- ✅ `reqcheck check JIRA-123` 명령어 하나 실행
- ✅ Jira 요구사항 + PR 코드를 자동으로 수집
- ✅ AI가 "구현 여부"를 자동 분석
- ✅ 리포트가 자동 생성되어 리뷰어는 판단에 집중!

> "수작업 비교에서 → 자동 분석 리포트로. 리뷰어의 시간을 아껴줍니다."

---

### [33] MCP란 무엇인가?

**MCP = Model Context Protocol**

AI가 외부 도구나 데이터에 접근할 수 있도록 만든 **표준 연결 방식**입니다.

**쉽게 말하면?**

| 비유 | 설명 |
|------|------|
| 🔌 USB 포트처럼 | USB로 여러 기기를 연결하듯, MCP로 AI에 여러 도구를 연결합니다 |
| 🌐 인터넷 검색처럼 | 우리가 구글로 정보를 찾듯, AI가 MCP로 GitHub 데이터를 찾습니다 |
| 🤖 비서에게 권한 주기 | 비서에게 회사 시스템 접근 권한을 주면 직접 자료를 찾아오는 것과 같습니다 |

```
AI (Copilot)  ←→  MCP 서버  ←→  외부 도구 (GitHub, Jira, DB ...)
```

---

### [34] MCP가 없으면 vs 있으면

**❌ MCP 없이 작업할 때:**
1. GitHub에서 PR diff를 직접 복사합니다
2. Copilot Chat에 붙여넣기합니다
3. AI에게 분석을 요청합니다
4. 결과를 직접 정리합니다

⚠️ 사람이 중간에서 데이터를 옮겨야 합니다

**✅ MCP가 있으면:**
1. AI에게 PR 번호만 알려줍니다
2. AI가 MCP를 통해 직접 PR을 읽습니다
3. AI가 자동으로 분석합니다
4. 결과가 바로 나옵니다

🎉 사람이 중간에서 옮기는 작업이 없어집니다!

---

### [35] GitHub MCP 서버 개요

GitHub에서 공식으로 제공하는 MCP 서버입니다. AI가 GitHub 데이터를 직접 읽을 수 있게 해줍니다.

| 기능 | 설명 |
|------|------|
| 📥 PR 읽기 | Pull Request의 정보, 변경 코드(diff), 변경된 파일 목록을 가져올 수 있습니다 |
| 📝 이슈 읽기 | GitHub Issues의 내용, 댓글, 라벨 등을 가져올 수 있습니다 |
| 📂 코드/파일 읽기 | 저장소의 파일 내용이나 디렉토리 구조를 확인할 수 있습니다 |
| 🔧 VS Code 연동 | VS Code Agent 모드에서 자동으로 연결할 수 있습니다 |

공식 Docker 이미지 (Windows 11에서 Docker Desktop 사용):
```
ghcr.io/github/github-mcp-server
```

---

### [36] (데모) VS Code에서 MCP 도구 목록 확인

1. **VS Code에서 Copilot Chat을 엽니다**
   - 왼쪽 사이드바의 Copilot 아이콘을 클릭하거나 `Ctrl + Shift + I`를 누르세요

2. **Agent 모드로 전환합니다**
   - Chat 창 상단의 모드 선택에서 "Agent"를 선택합니다

3. **아래 프롬프트를 입력합니다**

```
사용 가능한 GitHub MCP 도구 목록을 알려줘
```

> ✅ 성공 확인: 화면에 `pull_requests`, `get_file_contents` 등의 도구 목록이 보이면 성공입니다!

---

### [37] 우리가 사용할 MCP 도구 3가지

실습에서 이 도구들을 코드에서 직접 호출하여 GitHub 데이터를 가져옵니다.

| 도구 이름 | 메서드 | 하는 일 | 용도 |
|-----------|--------|---------|------|
| `pull_request_read` | `method: get` | PR 정보 가져오기 | PR의 제목, 설명, 상태, 작성자 등 기본 정보를 가져옵니다 |
| `pull_request_read` | `method: get_diff` | PR 변경 코드 가져오기 | 어떤 코드가 추가/수정/삭제됐는지 diff를 가져옵니다 |
| `pull_request_read` | `method: get_files` | 변경된 파일 목록 가져오기 | 어떤 파일이 영향을 받았는지 빠르게 확인합니다 |

> 💡 **실습에서는 이 도구들을 코드에서 직접 HTTP로 호출합니다 (MCP 프로토콜 사용)**

---

### [38] GitHub Models란?

**GitHub에서 제공하는 AI 모델 추론(Inference) API**

REST API 한 번 호출로 GPT-4.1, Claude 등 다양한 AI 모델을 사용할 수 있습니다.

| 특징 | 설명 |
|------|------|
| 🧠 다양한 모델 선택 | GPT-4.1, GPT-4.1 mini, Claude 3.5 Sonnet 등 여러 모델을 선택하여 사용 가능 |
| 🌐 REST API 방식 | HTTP 요청 하나로 AI 모델을 호출할 수 있어서 어떤 프로그래밍 언어에서든 사용 가능 |
| 💰 무료 사용 한도 | 무료 티어가 제공되어 실습 및 개인 프로젝트에 충분히 사용할 수 있습니다 |

API 호출 주소:
```
https://models.github.ai/inference/chat/completions
```

---

### [39] GitHub Models 사용 조건

**1. GitHub 계정**
- GitHub 계정이 필요합니다. 아직 없다면 github.com에서 무료로 만들 수 있어요.
- 💡 이미 VS Code에 로그인했다면 준비 완료!

**2. Personal Access Token (Fine-grained)**
- GitHub Models API를 호출하려면 인증 토큰이 필요합니다.
- 💡 **Fine-grained 토큰**으로 만들어야 합니다 (Classic 토큰이 아닙니다!)

**3. 토큰 권한 설정: Models → Read**
- 토큰 생성 시 권한(Permissions)에서 **Models: Read**를 선택해야 합니다.
- 💡 이 권한이 없으면 API 호출이 거부됩니다

> 📌 토큰 생성 경로 (Windows 11 브라우저에서):
> GitHub.com → Settings → Developer settings → Personal access tokens → Fine-grained tokens → Generate new token

---

### [40] GitHub Models: 구조화 출력(Structured Output)

AI에게 "일반 텍스트" 대신 **"정해진 JSON 형식"으로 답변하도록 요청**할 수 있습니다.

**📝 일반 텍스트 응답 (파싱 어려움):**
```
이 PR은 요구사항을 부분적으로
구현했습니다. 로그인 기능은
구현되었지만 비밀번호 검증이
누락되었습니다.
```

**📊 구조화 JSON 응답 (바로 사용 가능):**
```json
{
  "implemented": "partial",
  "score": 60,
  "missing": ["password_validation"]
}
```

**📋 API 요청에 이렇게 추가하면 됩니다:**
```json
{
  "response_format": {
    "type": "json_schema",
    "json_schema": {
      "name": "review_result",
      "schema": { ... 원하는 JSON 구조 정의 ... }
    }
  }
}
```

---

### [41] 왜 구조화 출력이 중요할까?

| 이유 | 설명 |
|------|------|
| 🔄 코드가 바로 파싱 가능 | JSON 형식이므로 Go 코드에서 `json.Unmarshal()`로 바로 읽을 수 있습니다. 텍스트를 일일이 문자열 파싱할 필요 없음! |
| 📊 일관된 결과 보장 | 매번 같은 형식의 응답이 나오므로 리포트를 자동으로 생성할 수 있습니다. 응답 형식이 바뀔 걱정 없음! |
| ⚡ 자동화에 필수 | 리포트 생성, Slack 알림, CI/CD 연동 등 자동화 파이프라인에 그대로 연결 가능합니다. 수동 작업 없이 바로 다음 단계로! |

> "구조화 출력 덕분에, AI의 답변을 코드가 바로 이해하고 처리할 수 있습니다."

---

### [42] 오늘 실습 전체 흐름 (아키텍처)

```
1. Jira API
   JIRA-123 → 요구사항 + AC + PR URL 추출
   (Jira Cloud REST API로 이슈 정보를 가져옵니다)

2. GitHub API
   PR URL → 변경된 코드(diff) 가져오기
   (GitHub REST API로 PR의 diff를 가져옵니다)

3. GitHub Models
   (요구사항 + diff) → AI 분석 → JSON 결과
   (AI가 요구사항과 코드를 비교 분석합니다)

4. 리포트 저장
   JSON 결과 → report.md 생성 + exit code
   (분석 결과를 파일로 저장합니다)
```

> **요약:** 이 4단계를 Go CLI 도구 안에 모두 구현합니다. 각 단계를 Copilot 프롬프트로 하나씩 만들어갈 예정입니다.

---

### [43] Windows 11 실습 환경 안내

모든 실습은 Windows 11 환경에서 진행합니다. 아래 도구들이 설치되어 있는지 확인하세요.

| 도구 | 설명 | 설치 명령어 |
|------|------|-------------|
| 💻 VS Code | Visual Studio Code 최신 버전 + GitHub Copilot 확장 설치 | `winget install Microsoft.VisualStudioCode` |
| 🐹 Go 언어 | Go 1.21 이상 설치. `go version` 명령어로 확인 | `winget install GoLang.Go` |
| 📦 Git | Git for Windows 설치. `git --version` 명령어로 확인 | `winget install Git.Git` |

**📋 PowerShell에서 한번에 확인하기 (복사하세요):**
```powershell
# PowerShell에서 실행
code --version; go version; git --version
```

---

### [44] 3교시 정리 & 실습 시작 안내

| 키워드 | 내용 |
|--------|------|
| 🔌 MCP | AI가 외부 도구(GitHub, Jira 등)를 직접 사용할 수 있게 해주는 표준 프로토콜 |
| 🧠 GitHub Models | REST API 한 번으로 GPT-4.1 등 AI 모델을 호출할 수 있는 서비스 |
| 📊 구조화 출력 | AI 응답을 JSON 형식으로 받아서 코드가 바로 처리할 수 있게 하는 기능 |
| 🏗️ 실습 아키텍처 | Jira → GitHub → AI 분석 → 리포트. 4단계 흐름을 Go CLI로 구현할 예정 |

🚀 **이제부터 3시간: 이 흐름을 직접 만듭니다!**

> **실습 방법:** 교안의 프롬프트를 Copilot Chat에 복사 → 생성된 코드를 파일에 저장 → PowerShell에서 실행 확인

---
