# Step 4: GitHub Models — AI 분석 + 평가 결과 생성

> **사용 방법:** 아래 프롬프트들을 Copilot Chat에 순서대로 복사해서 붙여넣으세요.
>
> 🖥️ **실습 환경:** Windows 11 | PowerShell | VS Code

---

## 4-A. GitHub Models HTTP 클라이언트

**Copilot Chat에 붙여넣기:**

```
Go로 GitHub Models REST API를 호출하는 클라이언트를
internal/models/client.go 에 만들어줘.

API 정보:
- 엔드포인트: https://models.github.ai/inference/chat/completions
- 인증 헤더: Authorization: Bearer {githubPat}
- Content-Type: application/json
- HTTP 타임아웃: 90초 (AI 응답은 느릴 수 있음)

[요청 구조체] ChatRequest
- Model: string (예: "openai/gpt-4.1")
- Messages: []Message
- ResponseFormat: *ResponseFormat (omitempty)
- MaxTokens: int (기본 2000)

[Message 구조체]
- Role: string ("system" 또는 "user")
- Content: string

[ResponseFormat 구조체]
- Type: string ("json_schema")
- JSONSchema: *JSONSchema

[JSONSchema 구조체]
- Name: string
- Strict: bool
- Schema: map[string]any

[응답 파싱]
- 응답은 OpenAI API와 동일한 JSON 구조:
  choices[0].message.content 에 결과 텍스트 있음

[함수 1] Chat(cfg *config.Config, systemPrompt, userPrompt string) (string, error)
- 일반 텍스트 응답용

[함수 2] ChatJSON(cfg *config.Config, systemPrompt, userPrompt string, schemaName string, schema map[string]any) ([]byte, error)
- JSON Schema 강제 응답용
- response_format 설정 포함

에러 처리:
- 401: "GitHub PAT에 Models:Read 권한이 필요합니다"
- 403: "GitHub Models 사용 권한이 없습니다 (조직 정책 확인)"
- 429: 3초 대기 후 1회 재시도, 재시도도 실패하면 에러
- 그 외: "GitHub Models API 오류: HTTP " + 상태코드
```

**저장:** `internal\models\client.go`

**확인:**
```powershell
go build ./...
```

---

## 4-B. 평가 결과 타입 정의

**Copilot Chat에 붙여넣기:**

```
Go로 reqcheck의 AI 평가 결과 구조를 정의하는
internal/models/types.go 를 만들어줘.

[EvalReport 구조체]
- Verdict string: "PASS", "PARTIAL", "FAIL" 중 하나
- ACResults []ACResult: AC 항목별 결과
- Gaps []string: 부족한 부분 목록
- Questions []string: 리뷰어를 위한 질문 (선택)

[ACResult 구조체]
- Description string: AC 내용
- Status string: "PASS" 또는 "FAIL"
- Evidence string: 근거 (파일명:줄번호 또는 "근거 없음")

이 구조체와 매핑되는 JSON Schema (map[string]any)를
GetEvalSchema() 함수로 반환해줘.
ChatJSON 함수에서 response_format으로 사용할 거야.
```

**저장:** `internal\models\types.go`

---

## 4-C. 평가 로직 (핵심!)

**Copilot Chat에 붙여넣기:**

```
Go로 Jira 이슈와 PR diff를 AI로 평가하는 함수를
internal/models/evaluator.go 에 만들어줘.

함수: Evaluate(cfg *config.Config, issue *jira.JiraIssue, diff string) (*EvalReport, error)

[System 프롬프트] (코드에 상수로 정의)
너는 시니어 소프트웨어 개발자이며 코드 리뷰어다.
아래 규칙을 반드시 따른다:
1. 판단은 반드시 제공된 PR diff 내용에 근거해야 한다.
2. diff에 근거가 없는 항목은 반드시 FAIL 처리한다.
3. 추측하지 않는다. diff에 있는 것만 판단한다.
4. 각 AC에 대해 어느 파일의 어느 부분이 구현했는지 명시한다.
5. JSON 형식으로만 답한다.

[User 프롬프트 생성] buildUserPrompt(issue, diff) string
아래 형식으로 조합:

=== Jira 이슈 ===
이슈 키: {issue.Key}
제목: {fields.Summary}
설명:
{ExtractText(fields.Description)}

=== PR diff ===
{diff의 앞 10000자}

=== 평가 요청 ===
위 Jira 이슈의 요구사항이 PR diff에서 구현되었는지 평가해줘.

[처리 흐름]
1. buildUserPrompt 로 프롬프트 생성
2. ChatJSON 호출 (GetEvalSchema 사용)
3. 응답 JSON을 EvalReport 로 언마샬
4. Verdict가 PASS/PARTIAL/FAIL 중 하나인지 검증
5. 아니면 에러 반환

diff 길이 제한: 10000자 초과 시 앞 10000자만 사용
(뒤에 "\n[diff가 너무 길어서 일부만 분석합니다]" 추가)
```

**저장:** `internal\models\evaluator.go`

**확인:**
```powershell
go build ./...
```

---

## 4-D. fixture 테스트

**Copilot Chat에 붙여넣기:**

```
Go로 GitHub Models 평가의 테스트를
internal/models/evaluator_test.go 에 만들어줘.

httptest.NewServer 를 사용해서 GitHub Models API를 모킹해.

테스트 1: TestEvaluate_Pass
- 모킹 서버가 PASS 판정 JSON 반환
- EvalReport.Verdict == "PASS" 확인

테스트 2: TestEvaluate_Fail
- 모킹 서버가 FAIL 판정 JSON 반환
- EvalReport.Verdict == "FAIL" 확인

테스트 3: TestEvaluate_401
- 모킹 서버가 401 반환
- 에러 메시지에 "Models:Read" 포함 확인
```

**저장:** `internal\models\evaluator_test.go`

**확인:**
```powershell
go test ./internal/models/...
```

---

## 이 단계 완료 기준

- [ ] `go build ./...` 성공
- [ ] `go test ./internal/models/...` 테스트 통과
- [ ] Evaluate 함수가 EvalReport를 정상 반환
- [ ] 401 에러 시 적절한 메시지 출력
- [ ] diff 10000자 제한 동작 확인
