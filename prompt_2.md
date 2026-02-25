# Step 2: Jira API 연동 — 이슈 조회 + PR URL 추출

> **사용 방법:** 아래 프롬프트들을 Copilot Chat에 순서대로 복사해서 붙여넣으세요.
>
> 🖥️ **실습 환경:** Windows 11 | PowerShell | VS Code

---

## 2-A. Jira 타입 정의 + HTTP 클라이언트

**Copilot Chat에 붙여넣기:**

```
Go로 Jira Cloud REST API에서 이슈 정보를 가져오는 코드를
internal/jira/ 폴더에 만들어줘.

[파일 1] internal/jira/types.go
아래 JSON 응답을 파싱하는 Go 구조체를 정의해줘:

{
  "key": "JIRA-123",
  "fields": {
    "summary": "이슈 제목",
    "description": { ... },   <- Atlassian Document Format (ADF)
    "comment": {
      "comments": [
        {
          "body": { ... },    <- ADF 형식
          "author": { "displayName": "홍길동" },
          "created": "2024-01-01T00:00:00.000+0000"
        }
      ]
    }
  }
}

구조체 이름:
- JiraIssue
- IssueFields
- CommentList
- Comment
- Author

[파일 2] internal/jira/client.go

함수: GetIssue(cfg *config.Config, key string) (*JiraIssue, error)

API 호출:
- URL: {jiraBaseUrl}/rest/api/3/issue/{key}?fields=summary,description,comment
- 인증: Basic Auth (base64(email:apiToken))
- 헤더: Accept: application/json
- HTTP 타임아웃: 30초

에러 처리:
- 401: "Jira 인증 실패: 이메일과 API 토큰을 확인하세요"
- 403: "Jira 접근 권한이 없습니다"
- 404: "이슈를 찾을 수 없습니다: " + key
- 그 외: "Jira API 오류: HTTP " + 상태코드

실행 환경은 Windows 11, PowerShell이야.
```

**저장:** `internal\jira\types.go`, `internal\jira\client.go`

**확인:**
```powershell
go build ./...
```

---

## 2-B. Jira ADF 텍스트 추출

**배경지식:**
Jira Cloud의 description과 comment는 일반 텍스트가 아니라
ADF(Atlassian Document Format)라는 JSON 구조로 저장됩니다.

예시:
```json
{
  "type": "doc",
  "content": [
    {
      "type": "paragraph",
      "content": [
        { "type": "text", "text": "실제 텍스트 내용" }
      ]
    }
  ]
}
```

**Copilot Chat에 붙여넣기:**

```
Go로 Jira의 ADF(Atlassian Document Format) 문서에서
일반 텍스트를 추출하는 함수를
internal/jira/adf.go 에 만들어줘.

ADF 구조:
- JSON 트리 구조 (interface{} 로 파싱됨)
- "type": "text" 인 노드의 "text" 필드가 실제 내용
- "type": "hardBreak", "paragraph" 는 줄바꿈 처리

함수: ExtractText(doc interface{}) string

처리 규칙:
1. doc이 nil이면 빈 문자열 반환
2. map[string]interface{} 를 재귀적으로 순회
3. type이 "text"면 "text" 필드 값을 수집
4. type이 "paragraph"면 앞에 "\n" 추가
5. type이 "hardBreak"면 "\n" 추가
6. content 배열이 있으면 재귀 처리

테스트도 같이 만들어줘 (internal/jira/adf_test.go):
- 일반 텍스트 추출 테스트
- 여러 단락 추출 테스트
- nil 입력 테스트
```

**저장:** `internal\jira\adf.go`, `internal\jira\adf_test.go`

**확인:**
```powershell
go test ./internal/jira/...
```

---

## 2-C. PR URL 추출 + jira 커맨드

**Copilot Chat에 붙여넣기:**

```
Go로 두 가지를 만들어줘.

[1] internal/jira/extractor.go

함수: ExtractPRURLs(issue *JiraIssue) []string

동작:
- issue.Fields.Description 에서 텍스트 추출 (ExtractText 사용)
- issue.Fields.Comment.Comments 의 모든 댓글에서 텍스트 추출
- 추출한 텍스트에서 GitHub PR URL 찾기
- 찾을 패턴: https://github.com/ 으로 시작하는 .../pull/숫자 URL
- 중복 제거
- 마지막 URL이 가장 앞에 오도록 정렬 (최신 PR 우선)
- URL이 없으면 빈 슬라이스 반환

[2] cmd/jira.go

reqcheck jira get [KEY] 커맨드 구현:
- config.json Load
- GetIssue 호출
- 아래 형식으로 출력:

=== JIRA-123 ===
제목: 이슈 제목
설명: (description 텍스트, 최대 300자)

발견된 PR URL:
  1. https://github.com/org/repo/pull/42

- PR URL이 없으면 "PR URL을 찾지 못했습니다." 출력
- 에러는 stderr + os.Exit(1)

추가로 reqcheck jira search [JQL] 커맨드도 만들어줘:
- API: GET /rest/api/3/search?jql={jql}&fields=summary,status
- 결과를 번호 + key + summary 형식으로 출력
```

**저장:** `internal\jira\extractor.go`, `cmd\jira.go`

**확인:**
```powershell
go build -o reqcheck.exe .
.\reqcheck.exe jira get JIRA-123
```

---

## 이 단계 완료 기준

- [ ] `go build ./...` 성공
- [ ] `go test ./internal/jira/...` 테스트 통과
- [ ] `.\reqcheck.exe jira get JIRA-123` 실행 시 이슈 정보 출력
- [ ] description에서 텍스트가 제대로 추출됨
- [ ] 댓글에서 GitHub PR URL이 추출됨
- [ ] 401 에러 시 "이메일과 API 토큰을 확인하세요" 메시지 출력
