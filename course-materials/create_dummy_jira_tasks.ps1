# ============================================================
#  Jira Dummy Task 생성 스크립트 (Windows PowerShell)
#  reqcheck CLI 실습용 — 약 30개의 테스트 이슈 생성
# ============================================================
#
#  사용법:
#    1. 아래 "수강생 설정" 섹션의 변수를 본인 환경에 맞게 입력
#    2. PowerShell에서 실행: .\create_dummy_jira_tasks.ps1
#    3. 생성된 이슈 키를 reqcheck CLI로 테스트
#
#  삭제:
#    .\create_dummy_jira_tasks.ps1 -Cleanup
#
# ============================================================

param(
    [switch]$Cleanup
)

# ══════════════════════════════════════════════════════════════
# 수강생 설정 — 아래 값을 본인 환경에 맞게 입력하세요
# ══════════════════════════════════════════════════════════════

# Jira Cloud URL (예: https://yourorg.atlassian.net)
$JIRA_BASE_URL = ""

# Jira 로그인 이메일 (예: user@example.com)
$JIRA_EMAIL = ""

# Jira API 토큰 (https://id.atlassian.com/manage-profile/security/api-tokens 에서 발급)
$JIRA_API_TOKEN = ""

# Jira 프로젝트 키 (예: REQ, DEMO, TEST 등)
$JIRA_PROJECT_KEY = ""

# GitHub 저장소 URL (예: https://github.com/demo-org/taskflow-api)
# PR URL 생성에 사용됩니다. 실제 존재하지 않아도 됩니다.
$GITHUB_REPO_URL = "https://github.com/demo-org/taskflow-api"

# Jira 이슈 타입 (기본: Task, 프로젝트에 따라 Story, Bug 등으로 변경 가능)
$ISSUE_TYPE = "Task"

# ══════════════════════════════════════════════════════════════
# 여기서부터는 수정하지 않아도 됩니다
# ══════════════════════════════════════════════════════════════

$ErrorActionPreference = "Stop"
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8

# ── 입력값 검증 ──────────────────────────────────────────────
if (-not $JIRA_BASE_URL -or -not $JIRA_EMAIL -or -not $JIRA_API_TOKEN -or -not $JIRA_PROJECT_KEY) {
    Write-Host ""
    Write-Host "============================================" -ForegroundColor Red
    Write-Host "  오류: Jira 설정이 비어 있습니다!" -ForegroundColor Red
    Write-Host "============================================" -ForegroundColor Red
    Write-Host ""
    Write-Host "  스크립트 상단의 아래 변수를 입력해주세요:" -ForegroundColor Yellow
    Write-Host '    $JIRA_BASE_URL    = "https://yourorg.atlassian.net"'
    Write-Host '    $JIRA_EMAIL       = "user@example.com"'
    Write-Host '    $JIRA_API_TOKEN   = "your-api-token"'
    Write-Host '    $JIRA_PROJECT_KEY = "REQ"'
    Write-Host ""
    exit 1
}

# URL 끝의 슬래시 제거
$JIRA_BASE_URL = $JIRA_BASE_URL.TrimEnd("/")
$GITHUB_REPO_URL = $GITHUB_REPO_URL.TrimEnd("/")

# ── 인증 헤더 ────────────────────────────────────────────────
$authBytes  = [System.Text.Encoding]::ASCII.GetBytes("${JIRA_EMAIL}:${JIRA_API_TOKEN}")
$authBase64 = [System.Convert]::ToBase64String($authBytes)
$headers = @{
    "Authorization" = "Basic $authBase64"
    "Content-Type"  = "application/json; charset=utf-8"
    "Accept"        = "application/json"
}

# ── ADF(Atlassian Document Format) 빌더 함수 ────────────────
function New-ADFText($text) {
    @{ type = "text"; text = $text }
}

function New-ADFBoldText($text) {
    @{
        type  = "text"
        text  = $text
        marks = @( @{ type = "strong" } )
    }
}

function New-ADFParagraph {
    param([object[]]$Content)
    @{
        type    = "paragraph"
        content = @($Content)
    }
}

function New-ADFHeading {
    param([string]$Text, [int]$Level = 3)
    @{
        type    = "heading"
        attrs   = @{ level = $Level }
        content = @( @{ type = "text"; text = $Text } )
    }
}

function New-ADFBulletList {
    param([string[]]$Items)
    @{
        type    = "bulletList"
        content = @(
            $Items | ForEach-Object {
                @{
                    type    = "listItem"
                    content = @(
                        @{
                            type    = "paragraph"
                            content = @( @{ type = "text"; text = $_ } )
                        }
                    )
                }
            }
        )
    }
}

function New-ADFDoc {
    param([object[]]$Content)
    @{
        type    = "doc"
        version = 1
        content = @($Content)
    }
}

function Build-IssueDescription {
    param(
        [string]$DescText,
        [string[]]$AcceptanceCriteria,
        [string]$ExtraNote = ""
    )
    $content = @()
    $content += New-ADFHeading -Text "설명" -Level 3
    $content += New-ADFParagraph -Content @( New-ADFText $DescText )
    if ($AcceptanceCriteria.Count -gt 0) {
        $content += New-ADFHeading -Text "Acceptance Criteria (AC)" -Level 3
        $content += New-ADFBulletList -Items $AcceptanceCriteria
    }
    if ($ExtraNote) {
        $content += New-ADFParagraph -Content @(
            (New-ADFBoldText "참고: "),
            (New-ADFText $ExtraNote)
        )
    }
    return (New-ADFDoc -Content $content)
}

# ── Jira API 호출 함수 ───────────────────────────────────────
function New-JiraIssue {
    param(
        [string]$Summary,
        [object]$Description,
        [string]$IssueType = $ISSUE_TYPE
    )
    $body = @{
        fields = @{
            project     = @{ key = $JIRA_PROJECT_KEY }
            issuetype   = @{ name = $IssueType }
            summary     = $Summary
            description = $Description
        }
    } | ConvertTo-Json -Depth 30 -Compress

    $utf8Body = [System.Text.Encoding]::UTF8.GetBytes($body)
    $response = Invoke-RestMethod `
        -Uri "$JIRA_BASE_URL/rest/api/3/issue" `
        -Method POST `
        -Headers $headers `
        -Body $utf8Body
    return $response
}

function Add-JiraComment {
    param(
        [string]$IssueKey,
        [string]$CommentText
    )
    $commentAdf = New-ADFDoc -Content @(
        New-ADFParagraph -Content @( New-ADFText $CommentText )
    )
    $body = @{ body = $commentAdf } | ConvertTo-Json -Depth 20 -Compress
    $utf8Body = [System.Text.Encoding]::UTF8.GetBytes($body)
    Invoke-RestMethod `
        -Uri "$JIRA_BASE_URL/rest/api/3/issue/$IssueKey/comment" `
        -Method POST `
        -Headers $headers `
        -Body $utf8Body | Out-Null
}

function Remove-JiraIssue {
    param([string]$IssueKey)
    Invoke-RestMethod `
        -Uri "$JIRA_BASE_URL/rest/api/3/issue/$IssueKey" `
        -Method DELETE `
        -Headers $headers | Out-Null
}

# ── 이슈 데이터 정의 (30개) ──────────────────────────────────
$issueData = @(
    # ─────────────────────────────────────────────────────────
    # 1-5: 인증/사용자 관리
    # ─────────────────────────────────────────────────────────
    @{
        summary  = "사용자 이메일/비밀번호 로그인 API 구현"
        desc     = "사용자가 이메일과 비밀번호를 입력하여 로그인할 수 있는 REST API를 구현합니다. 로그인 성공 시 JWT 토큰을 발급하고, 실패 시 적절한 에러 메시지를 반환합니다."
        ac       = @(
            "POST /api/auth/login 엔드포인트가 구현되어 있어야 한다",
            "이메일 형식이 올바르지 않으면 400 에러를 반환해야 한다",
            "비밀번호가 틀리면 401 에러를 반환해야 한다",
            "로그인 성공 시 JWT access token과 refresh token을 반환해야 한다",
            "로그인 시도 로그를 기록해야 한다"
        )
        prNum    = 1
        prComment = "로그인 API PR 올렸습니다. 이메일 검증과 JWT 발급 로직 포함했습니다. 리뷰 부탁드립니다."
    },
    @{
        summary  = "Google OAuth 소셜 로그인 연동"
        desc     = "Google OAuth 2.0을 이용한 소셜 로그인 기능을 구현합니다. 최초 로그인 시 사용자 계정을 자동 생성하고, 이미 계정이 있는 경우 기존 계정에 연결합니다."
        ac       = @(
            "GET /api/auth/google 엔드포인트로 Google OAuth 인증 URL을 반환해야 한다",
            "GET /api/auth/google/callback 으로 인증 코드를 받아 처리해야 한다",
            "Google 프로필에서 이메일, 이름, 프로필 사진을 가져와야 한다",
            "신규 사용자는 자동으로 계정이 생성되어야 한다",
            "기존 사용자는 Google 계정이 연결되어야 한다"
        )
        prNum    = 2
        prComment = "Google OAuth 연동 PR입니다. passport-google-oauth20 패키지를 사용했습니다."
    },
    @{
        summary  = "비밀번호 재설정 기능 구현"
        desc     = "사용자가 비밀번호를 잊어버렸을 때 이메일을 통해 비밀번호를 재설정할 수 있는 기능을 구현합니다. 재설정 토큰의 유효기간은 30분입니다."
        ac       = @(
            "POST /api/auth/forgot-password 로 재설정 이메일을 발송해야 한다",
            "재설정 토큰은 30분 후 만료되어야 한다",
            "POST /api/auth/reset-password 로 새 비밀번호를 설정할 수 있어야 한다",
            "만료된 토큰 사용 시 400 에러를 반환해야 한다",
            "비밀번호 재설정 후 기존 세션은 모두 무효화되어야 한다"
        )
        prNum    = 3
        prComment = "비밀번호 재설정 PR입니다. 이메일 발송은 SendGrid를 사용했습니다."
    },
    @{
        summary  = "사용자 프로필 조회 및 수정 API"
        desc     = "로그인한 사용자가 자신의 프로필 정보를 조회하고 수정할 수 있는 API를 구현합니다. 프로필 사진 업로드 기능도 포함합니다."
        ac       = @(
            "GET /api/users/me 로 내 프로필 정보를 조회할 수 있어야 한다",
            "PATCH /api/users/me 로 이름, 직책, 소개를 수정할 수 있어야 한다",
            "POST /api/users/me/avatar 로 프로필 사진을 업로드할 수 있어야 한다",
            "프로필 사진은 최대 5MB, JPG/PNG만 허용해야 한다",
            "인증되지 않은 요청은 401 에러를 반환해야 한다"
        )
        prNum    = 4
        inDesc   = $true
    },
    @{
        summary  = "JWT 토큰 갱신(refresh) 로직 구현"
        desc     = "Access Token이 만료되었을 때 Refresh Token을 사용하여 새 Access Token을 발급받는 기능을 구현합니다. Refresh Token Rotation 방식을 적용합니다."
        ac       = @(
            "POST /api/auth/refresh 엔드포인트가 구현되어야 한다",
            "유효한 refresh token으로 새 access token을 발급받을 수 있어야 한다",
            "refresh token 사용 시 새 refresh token도 함께 발급되어야 한다 (rotation)",
            "만료된 refresh token 사용 시 401 에러를 반환해야 한다",
            "이미 사용된 refresh token 재사용 시 모든 토큰을 무효화해야 한다"
        )
        prNum    = 5
        prComment = "JWT refresh rotation 구현했습니다. Redis에 토큰 블랙리스트를 관리합니다."
    },

    # ─────────────────────────────────────────────────────────
    # 6-10: 프로젝트/태스크 CRUD
    # ─────────────────────────────────────────────────────────
    @{
        summary  = "프로젝트 생성 API 구현"
        desc     = "새로운 프로젝트를 생성할 수 있는 API를 구현합니다. 프로젝트 생성 시 기본 칼럼(To Do, In Progress, Done)이 자동으로 생성됩니다."
        ac       = @(
            "POST /api/projects 로 프로젝트를 생성할 수 있어야 한다",
            "프로젝트 이름은 필수 입력이며, 빈 문자열은 허용하지 않아야 한다",
            "생성 시 기본 칼럼 3개(To Do, In Progress, Done)가 자동 생성되어야 한다",
            "프로젝트 생성자가 자동으로 관리자(admin) 역할을 받아야 한다",
            "같은 이름의 프로젝트가 존재하면 409 에러를 반환해야 한다"
        )
        prNum    = 6
        prComment = "프로젝트 생성 API PR 올립니다. 기본 칼럼 자동 생성 로직 포함되어 있습니다."
    },
    @{
        summary  = "태스크 목록 조회 API (페이지네이션 포함)"
        desc     = "프로젝트별 태스크 목록을 조회하는 API를 구현합니다. 커서 기반 페이지네이션을 적용하고, 상태별 필터링 기능을 포함합니다."
        ac       = @(
            "GET /api/projects/:id/tasks 로 태스크 목록을 조회할 수 있어야 한다",
            "커서 기반 페이지네이션이 동작해야 한다 (limit, cursor 파라미터)",
            "status 파라미터로 상태별 필터링이 가능해야 한다",
            "기본 정렬은 생성일 역순(최신순)이어야 한다",
            "응답에 totalCount와 hasMore 필드가 포함되어야 한다"
        )
        prNum    = 7
        prComment = "태스크 목록 API 구현. cursor 기반 페이지네이션과 상태 필터 포함했습니다."
    },
    @{
        summary  = "태스크 상태 변경 API"
        desc     = "태스크의 상태를 변경하는 API를 구현합니다. 유효하지 않은 상태 전환은 거부합니다. (예: Done → To Do 는 불가)"
        ac       = @(
            "PATCH /api/tasks/:id/status 로 상태를 변경할 수 있어야 한다",
            "유효한 상태 전환만 허용해야 한다 (To Do→In Progress, In Progress→Done 등)",
            "잘못된 상태 전환 시 422 에러와 허용 가능한 상태 목록을 반환해야 한다",
            "상태 변경 시 변경 이력(history)이 기록되어야 한다",
            "담당자에게 상태 변경 알림이 전송되어야 한다"
        )
        prNum    = 8
        prComment = "상태 전환 로직 구현 PR. 상태 머신 패턴 적용했습니다. $GITHUB_REPO_URL/pull/8"
    },
    @{
        summary  = "태스크 검색 기능 (제목/설명 풀텍스트 검색)"
        desc     = "태스크의 제목과 설명을 대상으로 풀텍스트 검색을 수행하는 기능을 구현합니다. 검색 결과는 관련도 순으로 정렬합니다."
        ac       = @(
            "GET /api/tasks/search?q=keyword 엔드포인트가 구현되어야 한다",
            "제목과 설명 모두에서 검색되어야 한다",
            "한글 검색이 정상 동작해야 한다",
            "검색 결과는 관련도 순으로 정렬되어야 한다",
            "검색어가 비어있으면 400 에러를 반환해야 한다"
        )
        # PR 없음 (reqcheck에서 PR URL 없는 케이스 테스트용)
    },
    @{
        summary  = "태스크 삭제 시 소프트 딜리트 적용"
        desc     = "태스크 삭제 시 데이터베이스에서 실제 삭제하지 않고, deleted_at 필드를 설정하여 소프트 딜리트를 적용합니다. 삭제된 태스크는 목록 조회에서 제외합니다."
        ac       = @(
            "DELETE /api/tasks/:id 호출 시 deleted_at 타임스탬프가 설정되어야 한다",
            "소프트 딜리트된 태스크는 일반 조회에서 제외되어야 한다",
            "관리자는 삭제된 태스크 목록을 조회할 수 있어야 한다 (GET /api/tasks?deleted=true)",
            "삭제된 태스크를 복원할 수 있어야 한다 (POST /api/tasks/:id/restore)",
            "삭제 후 30일이 지나면 배치 작업으로 영구 삭제되어야 한다"
        )
        prNum    = 10
        inDesc   = $true
    },

    # ─────────────────────────────────────────────────────────
    # 11-15: 프론트엔드/UI
    # ─────────────────────────────────────────────────────────
    @{
        summary  = "대시보드 페이지 레이아웃 구현"
        desc     = "사용자가 로그인 후 처음 보는 대시보드 페이지의 레이아웃을 구현합니다. 프로젝트 목록, 내 태스크 요약, 최근 활동을 표시합니다."
        ac       = @(
            "대시보드 페이지가 /dashboard 경로로 접근 가능해야 한다",
            "좌측 사이드바에 프로젝트 목록이 표시되어야 한다",
            "중앙에 내 태스크 요약 (To Do, In Progress 개수)이 표시되어야 한다",
            "우측에 최근 활동 피드가 표시되어야 한다",
            "반응형 레이아웃으로 모바일에서도 정상 표시되어야 한다"
        )
        prNum    = 11
        prComment = "대시보드 레이아웃 PR입니다. CSS Grid 기반으로 구현했습니다."
    },
    @{
        summary  = "태스크 카드 컴포넌트 구현"
        desc     = "칸반 보드에서 사용할 태스크 카드 UI 컴포넌트를 구현합니다. 제목, 담당자 아바타, 우선순위 라벨, 마감일을 표시합니다."
        ac       = @(
            "태스크 카드에 제목이 표시되어야 한다 (최대 2줄, 초과 시 말줄임)",
            "담당자 아바타가 카드 하단에 표시되어야 한다",
            "우선순위에 따라 색상이 다른 라벨이 표시되어야 한다 (긴급-빨강, 높음-주황, 보통-파랑, 낮음-회색)",
            "마감일이 지났으면 빨간색으로 표시되어야 한다",
            "카드 클릭 시 태스크 상세 모달이 열려야 한다"
        )
        prNum    = 12
        prComment = "태스크 카드 컴포넌트 구현 PR. Storybook에 테스트도 추가했습니다."
    },
    @{
        summary  = "다크 모드 지원 추가"
        desc     = "애플리케이션에 다크 모드를 추가합니다. 사용자가 토글로 라이트/다크 모드를 전환할 수 있으며, 선택한 모드는 로컬 스토리지에 저장됩니다."
        ac       = @(
            "헤더에 다크 모드 토글 버튼이 있어야 한다",
            "다크 모드 전환 시 모든 컴포넌트의 색상이 변경되어야 한다",
            "선택한 모드가 로컬 스토리지에 저장되어야 한다",
            "시스템 설정(prefers-color-scheme)을 기본값으로 사용해야 한다",
            "다크 모드에서 텍스트 가독성이 확보되어야 한다 (대비 비율 4.5:1 이상)"
        )
        # PR 없음 (reqcheck에서 PR URL 없는 케이스 테스트용)
    },
    @{
        summary  = "알림 드롭다운 컴포넌트 구현"
        desc     = "헤더의 알림 아이콘을 클릭하면 표시되는 알림 드롭다운을 구현합니다. 읽지 않은 알림의 개수를 배지로 표시합니다."
        ac       = @(
            "헤더에 알림 벨 아이콘이 표시되어야 한다",
            "읽지 않은 알림 개수가 배지로 표시되어야 한다",
            "클릭 시 최근 알림 10개가 드롭다운으로 표시되어야 한다",
            "알림 항목 클릭 시 해당 페이지로 이동하고 읽음 처리되어야 한다",
            "모든 알림 읽음 처리 버튼이 있어야 한다"
        )
        prNum    = 14
        prComment = "알림 드롭다운 PR. WebSocket으로 실시간 알림도 추후 연동 예정입니다."
    },
    @{
        summary  = "태스크 드래그 앤 드롭 구현"
        desc     = "칸반 보드에서 태스크 카드를 드래그 앤 드롭으로 다른 칼럼으로 이동할 수 있는 기능을 구현합니다. 같은 칼럼 내 순서 변경도 지원합니다."
        ac       = @(
            "태스크 카드를 드래그하여 다른 칼럼으로 이동할 수 있어야 한다",
            "드래그 중인 카드는 시각적으로 구분되어야 한다 (반투명 등)",
            "드롭 위치에 가이드라인이 표시되어야 한다",
            "같은 칼럼 내에서 순서를 변경할 수 있어야 한다",
            "이동 완료 시 서버에 상태 변경 API 호출이 이루어져야 한다"
        )
        prNum    = 15
        prComment = "D&D 구현 PR. react-beautiful-dnd 라이브러리 사용했습니다. $GITHUB_REPO_URL/pull/15"
    },

    # ─────────────────────────────────────────────────────────
    # 16-20: API/연동
    # ─────────────────────────────────────────────────────────
    @{
        summary  = "Slack 웹훅 알림 연동"
        desc     = "태스크 상태가 변경되면 연결된 Slack 채널에 알림 메시지를 전송하는 기능을 구현합니다. Incoming Webhook URL을 프로젝트 설정에서 관리합니다."
        ac       = @(
            "프로젝트 설정에서 Slack Webhook URL을 등록할 수 있어야 한다",
            "태스크 상태 변경 시 Slack 메시지가 전송되어야 한다",
            "메시지에 태스크 제목, 변경자, 변경 내용이 포함되어야 한다",
            "Webhook 호출 실패 시 에러를 로깅하되 메인 로직은 영향받지 않아야 한다",
            "알림 전송은 비동기로 처리되어야 한다"
        )
        prNum    = 16
        prComment = "Slack 연동 PR입니다. 비동기 큐(Bull)를 사용해서 알림을 전송합니다."
    },
    @{
        summary  = "이메일 알림 서비스 구현"
        desc     = "태스크 배정, 마감일 임박, 댓글 알림을 이메일로 전송하는 서비스를 구현합니다. 사용자별로 알림 수신 여부를 설정할 수 있습니다."
        ac       = @(
            "태스크 배정 시 담당자에게 이메일 알림이 전송되어야 한다",
            "마감일 24시간 전에 알림 이메일이 전송되어야 한다",
            "댓글 작성 시 관련자에게 이메일이 전송되어야 한다",
            "사용자별 이메일 알림 on/off 설정이 가능해야 한다",
            "이메일 템플릿은 HTML 형식이어야 한다"
        )
        # PR 없음 (reqcheck에서 PR URL 없는 케이스 테스트용)
    },
    @{
        summary  = "REST API 응답 형식 표준화"
        desc     = "모든 REST API의 응답 형식을 통일합니다. 성공/실패 모두 동일한 구조의 JSON을 반환하도록 미들웨어를 구현합니다."
        ac       = @(
            '성공 응답: {"status":"success","data":{...}} 형식이어야 한다',
            '실패 응답: {"status":"error","message":"...","code":"ERR_XXX"} 형식이어야 한다',
            "모든 에러에 고유한 에러 코드(ERR_ 접두사)가 부여되어야 한다",
            "400, 401, 403, 404, 500 에러가 적절한 메시지와 함께 반환되어야 한다",
            "API 버전 정보가 응답 헤더(X-API-Version)에 포함되어야 한다"
        )
        prNum    = 18
        inDesc   = $true
    },
    @{
        summary  = "API Rate Limiting 미들웨어 구현"
        desc     = "API 남용을 방지하기 위한 Rate Limiting 미들웨어를 구현합니다. IP 기반과 사용자 기반 두 가지 제한을 적용합니다."
        ac       = @(
            "IP당 분당 100회 요청 제한이 적용되어야 한다",
            "인증된 사용자는 분당 300회까지 허용되어야 한다",
            "제한 초과 시 429 Too Many Requests 응답을 반환해야 한다",
            "응답 헤더에 X-RateLimit-Remaining, X-RateLimit-Reset이 포함되어야 한다",
            "Redis를 사용하여 분산 환경에서도 동작해야 한다"
        )
        prNum    = 19
        prComment = "Rate Limiting PR 올립니다. sliding window 알고리즘 적용했습니다."
    },
    @{
        summary  = "Swagger(OpenAPI) API 문서 자동 생성"
        desc     = "코드의 주석/어노테이션을 기반으로 Swagger(OpenAPI 3.0) 문서를 자동 생성하는 기능을 추가합니다. /api-docs 경로로 접근 가능하게 합니다."
        ac       = @(
            "/api-docs 경로에서 Swagger UI가 표시되어야 한다",
            "모든 API 엔드포인트가 문서에 포함되어야 한다",
            "요청/응답 스키마가 자동으로 생성되어야 한다",
            "인증 방식(Bearer Token)이 문서에 명시되어야 한다",
            "API 버전과 서버 URL이 올바르게 표시되어야 한다"
        )
        prNum    = 20
        prComment = "Swagger 설정 PR입니다. swagger-jsdoc + swagger-ui-express 사용했습니다."
    },

    # ─────────────────────────────────────────────────────────
    # 21-25: 데이터베이스/성능
    # ─────────────────────────────────────────────────────────
    @{
        summary  = "데이터베이스 마이그레이션 스크립트 작성"
        desc     = "현재 데이터베이스 스키마의 변경 이력을 관리하는 마이그레이션 시스템을 구축합니다. 버전별 up/down 마이그레이션을 지원합니다."
        ac       = @(
            "마이그레이션 명령어(migrate up/down/status)가 동작해야 한다",
            "각 마이그레이션 파일에 up/down SQL이 포함되어야 한다",
            "마이그레이션 적용 이력이 별도 테이블에 기록되어야 한다",
            "실패 시 자동 롤백되어야 한다",
            "CI/CD 파이프라인에서 자동 실행 가능해야 한다"
        )
        prNum    = 21
        prComment = "DB 마이그레이션 스크립트 PR입니다. golang-migrate 라이브러리 사용했습니다."
    },
    @{
        summary  = "태스크 조회 쿼리 인덱스 최적화"
        desc     = "태스크 목록 조회 시 느린 쿼리를 개선하기 위해 적절한 인덱스를 추가합니다. EXPLAIN 분석 결과를 근거로 최적화합니다."
        ac       = @(
            "태스크 목록 조회 쿼리의 실행 시간이 100ms 이하여야 한다 (10만건 기준)",
            "project_id + status 복합 인덱스가 추가되어야 한다",
            "created_at 인덱스가 추가되어야 한다",
            "검색 기능용 전문 검색 인덱스가 추가되어야 한다",
            "EXPLAIN 분석 결과가 문서로 첨부되어야 한다"
        )
        prNum    = 22
        prComment = "인덱스 최적화 PR. EXPLAIN 분석 결과 첨부했습니다. 조회 속도 300ms → 15ms로 개선됐습니다."
    },
    @{
        summary  = "Redis 캐시 레이어 추가"
        desc     = "자주 조회되는 데이터(프로젝트 정보, 사용자 프로필)에 Redis 캐시를 적용합니다. 캐시 무효화 전략은 Write-Through 방식을 사용합니다."
        ac       = @(
            "프로젝트 정보 조회 시 Redis 캐시를 먼저 확인해야 한다",
            "캐시 미스 시 DB에서 조회 후 캐시에 저장해야 한다",
            "데이터 수정 시 관련 캐시가 즉시 무효화되어야 한다",
            "캐시 TTL은 30분으로 설정되어야 한다",
            "Redis 연결 실패 시 DB 직접 조회로 폴백되어야 한다"
        )
        # PR 없음 (reqcheck에서 PR URL 없는 케이스 테스트용)
    },
    @{
        summary  = "데이터베이스 커넥션 풀 설정 최적화"
        desc     = "데이터베이스 커넥션 풀 설정을 최적화하여 동시 요청 처리 성능을 개선합니다. 현재 커넥션 부족으로 간헐적 타임아웃이 발생하고 있습니다."
        ac       = @(
            "최대 커넥션 수를 환경변수로 설정할 수 있어야 한다",
            "유휴 커넥션 타임아웃이 설정되어야 한다",
            "커넥션 풀 상태를 헬스체크 API에서 확인할 수 있어야 한다",
            "커넥션 획득 실패 시 재시도 로직이 있어야 한다",
            "커넥션 풀 메트릭이 로깅되어야 한다"
        )
        prNum    = 24
        inDesc   = $true
    },
    @{
        summary  = "느린 쿼리 로깅 미들웨어 구현"
        desc     = "실행 시간이 임계값(500ms)을 초과하는 DB 쿼리를 자동으로 로깅하는 미들웨어를 구현합니다. 운영 환경에서 성능 병목을 식별하는 데 활용합니다."
        ac       = @(
            "500ms 이상 걸리는 쿼리가 자동으로 로깅되어야 한다",
            "로그에 쿼리 내용, 실행 시간, 호출 위치가 포함되어야 한다",
            "임계값을 환경변수로 변경할 수 있어야 한다",
            "로그 형식은 JSON이어야 한다 (ELK 연동용)",
            "개발 환경에서는 모든 쿼리를 로깅할 수 있는 옵션이 있어야 한다"
        )
        prNum    = 25
        prComment = "Slow query logging PR입니다. Prisma middleware로 구현했습니다."
    },

    # ─────────────────────────────────────────────────────────
    # 26-30: 보안/테스트
    # ─────────────────────────────────────────────────────────
    @{
        summary  = "XSS 방지 입력 검증 미들웨어 구현"
        desc     = "사용자 입력에 포함된 악성 스크립트를 차단하는 XSS 방지 미들웨어를 구현합니다. HTML 태그와 JavaScript 코드를 이스케이프 처리합니다."
        ac       = @(
            "모든 POST/PUT/PATCH 요청의 body에 대해 XSS 검증이 수행되어야 한다",
            "<script> 태그가 포함된 입력은 이스케이프 처리되어야 한다",
            "이미지 태그의 onerror 등 이벤트 핸들러가 제거되어야 한다",
            "마크다운 입력은 허용하되 HTML 태그는 제거해야 한다",
            "XSS 시도가 감지되면 보안 로그에 기록되어야 한다"
        )
        prNum    = 26
        prComment = "XSS 방지 미들웨어 PR. DOMPurify와 helmet 패키지를 사용했습니다."
    },
    @{
        summary  = "CORS 설정 및 보안 헤더 추가"
        desc     = "Cross-Origin Resource Sharing(CORS) 정책을 설정하고, 보안 관련 HTTP 헤더를 추가합니다. 허용된 도메인만 API에 접근할 수 있도록 제한합니다."
        ac       = @(
            "허용된 도메인 목록을 환경변수로 관리할 수 있어야 한다",
            "허용되지 않은 도메인에서의 요청은 차단되어야 한다",
            "X-Content-Type-Options: nosniff 헤더가 포함되어야 한다",
            "Strict-Transport-Security 헤더가 포함되어야 한다",
            "X-Frame-Options: DENY 헤더가 포함되어야 한다"
        )
        prNum    = 27
        prComment = "CORS + 보안 헤더 PR입니다. helmet 미들웨어로 구현했습니다."
    },
    @{
        summary  = "단위 테스트 커버리지 80% 달성"
        desc     = "현재 45%인 단위 테스트 커버리지를 80% 이상으로 올립니다. 특히 비즈니스 로직이 포함된 서비스 레이어의 테스트를 보강합니다."
        ac       = @(
            "전체 코드 커버리지가 80% 이상이어야 한다",
            "서비스 레이어 커버리지가 90% 이상이어야 한다",
            "모든 에러 핸들링 경로에 대한 테스트가 있어야 한다",
            "외부 의존성(DB, Redis, API)은 모킹 처리되어야 한다",
            "테스트 실행 시간이 30초 이내여야 한다"
        )
        # PR 없음 (reqcheck에서 PR URL 없는 케이스 테스트용)
    },
    @{
        summary  = "API 통합 테스트 작성"
        desc     = "주요 API 엔드포인트에 대한 통합 테스트를 작성합니다. 테스트 데이터베이스를 사용하여 실제 HTTP 요청/응답 흐름을 검증합니다."
        ac       = @(
            "로그인/회원가입 플로우 통합 테스트가 있어야 한다",
            "프로젝트 CRUD 통합 테스트가 있어야 한다",
            "태스크 CRUD + 상태 변경 통합 테스트가 있어야 한다",
            "테스트 전후로 테스트 DB가 초기화되어야 한다",
            "CI 환경에서 자동 실행 가능해야 한다"
        )
        prNum    = 29
        inDesc   = $true
    },
    @{
        summary  = "비밀번호 해싱 알고리즘 bcrypt 적용"
        desc     = "현재 SHA256으로 저장 중인 비밀번호 해싱을 bcrypt로 변경합니다. 기존 사용자의 비밀번호는 다음 로그인 시 자동으로 마이그레이션합니다."
        ac       = @(
            "신규 가입 시 비밀번호가 bcrypt로 해싱되어야 한다",
            "bcrypt cost factor는 12로 설정되어야 한다",
            "기존 SHA256 비밀번호 사용자가 로그인하면 bcrypt로 자동 변환되어야 한다",
            "비밀번호 해싱 알고리즘이 코드에 하드코딩되지 않고 설정 가능해야 한다",
            "마이그레이션 진행률을 로그로 확인할 수 있어야 한다"
        )
        prNum    = 30
        prComment = "bcrypt 마이그레이션 PR입니다. 기존 SHA256 사용자 점진적 마이그레이션 로직 포함했습니다."
    }
)

# ── Cleanup 모드 ─────────────────────────────────────────────
if ($Cleanup) {
    $logFile = Join-Path $PSScriptRoot "created_issues.txt"
    if (-not (Test-Path $logFile)) {
        Write-Host "삭제할 이슈 목록 파일(created_issues.txt)이 없습니다." -ForegroundColor Yellow
        exit 0
    }
    $keys = Get-Content $logFile
    Write-Host ""
    Write-Host "====================================" -ForegroundColor Cyan
    Write-Host "  Jira Dummy 이슈 삭제 시작" -ForegroundColor Cyan
    Write-Host "  대상: $($keys.Count)개 이슈" -ForegroundColor Cyan
    Write-Host "====================================" -ForegroundColor Cyan
    Write-Host ""

    $deleted = 0
    foreach ($key in $keys) {
        if ([string]::IsNullOrWhiteSpace($key)) { continue }
        try {
            Remove-JiraIssue -IssueKey $key
            Write-Host "  [삭제] $key" -ForegroundColor Green
            $deleted++
        } catch {
            Write-Host "  [실패] $key - $($_.Exception.Message)" -ForegroundColor Red
        }
    }
    Remove-Item $logFile -ErrorAction SilentlyContinue
    Write-Host ""
    Write-Host "완료! $deleted 개 이슈가 삭제되었습니다." -ForegroundColor Green
    exit 0
}

# ── 이슈 생성 실행 ───────────────────────────────────────────
Write-Host ""
Write-Host "====================================" -ForegroundColor Cyan
Write-Host "  Jira Dummy Task 생성 시작" -ForegroundColor Cyan
Write-Host "====================================" -ForegroundColor Cyan
Write-Host "  Jira:     $JIRA_BASE_URL" -ForegroundColor Gray
Write-Host "  프로젝트: $JIRA_PROJECT_KEY" -ForegroundColor Gray
Write-Host "  이슈 수:  $($issueData.Count)개" -ForegroundColor Gray
Write-Host "  GitHub:   $GITHUB_REPO_URL" -ForegroundColor Gray
Write-Host "====================================" -ForegroundColor Cyan
Write-Host ""

# 연결 테스트
Write-Host "[0/$($issueData.Count)] Jira 연결 테스트..." -ForegroundColor Yellow
try {
    Invoke-RestMethod `
        -Uri "$JIRA_BASE_URL/rest/api/3/myself" `
        -Method GET `
        -Headers $headers | Out-Null
    Write-Host "  Jira 연결 성공!" -ForegroundColor Green
} catch {
    Write-Host ""
    Write-Host "  Jira 연결 실패!" -ForegroundColor Red
    Write-Host "  에러: $($_.Exception.Message)" -ForegroundColor Red
    Write-Host ""
    Write-Host "  확인사항:" -ForegroundColor Yellow
    Write-Host "    - JIRA_BASE_URL 이 올바른지 확인하세요" -ForegroundColor Yellow
    Write-Host "    - JIRA_EMAIL 이 Jira 계정 이메일과 동일한지 확인하세요" -ForegroundColor Yellow
    Write-Host "    - JIRA_API_TOKEN 이 유효한지 확인하세요" -ForegroundColor Yellow
    exit 1
}

$createdKeys = @()
$logFile = Join-Path $PSScriptRoot "created_issues.txt"
$successCount = 0
$failCount = 0

for ($i = 0; $i -lt $issueData.Count; $i++) {
    $issue = $issueData[$i]
    $num = $i + 1
    Write-Host "[$num/$($issueData.Count)] $($issue.summary)..." -ForegroundColor Yellow -NoNewline

    try {
        # 설명 ADF 구성
        $extraNote = ""
        if ($issue.inDesc -and $issue.prNum) {
            $extraNote = "관련 PR: $GITHUB_REPO_URL/pull/$($issue.prNum)"
        }
        $descAdf = Build-IssueDescription `
            -DescText $issue.desc `
            -AcceptanceCriteria $issue.ac `
            -ExtraNote $extraNote

        # 이슈 생성
        $result = New-JiraIssue `
            -Summary $issue.summary `
            -Description $descAdf

        $issueKey = $result.key
        $createdKeys += $issueKey

        # PR URL 댓글 추가 (inDesc가 아닌 경우)
        if ($issue.prNum -and -not $issue.inDesc) {
            $commentText = if ($issue.prComment) { $issue.prComment } else { "PR 올렸습니다. 리뷰 부탁드립니다." }
            # 댓글에 PR URL이 명시적으로 포함되지 않은 경우 추가
            if ($commentText -notmatch "github\.com/.+/pull/\d+") {
                $commentText += "`nPR: $GITHUB_REPO_URL/pull/$($issue.prNum)"
            }
            Add-JiraComment -IssueKey $issueKey -CommentText $commentText
        }

        Write-Host " $issueKey" -ForegroundColor Green
        $successCount++
    } catch {
        Write-Host " 실패" -ForegroundColor Red
        Write-Host "    에러: $($_.Exception.Message)" -ForegroundColor Red
        $failCount++
    }

    # API Rate Limit 방지
    Start-Sleep -Milliseconds 300
}

# 생성된 이슈 키를 파일에 저장 (Cleanup용)
if ($createdKeys.Count -gt 0) {
    $createdKeys | Out-File -FilePath $logFile -Encoding UTF8
}

# ── 결과 요약 ────────────────────────────────────────────────
Write-Host ""
Write-Host "====================================" -ForegroundColor Cyan
Write-Host "  생성 완료!" -ForegroundColor Cyan
Write-Host "====================================" -ForegroundColor Cyan
Write-Host "  성공: $successCount 개" -ForegroundColor Green
if ($failCount -gt 0) {
    Write-Host "  실패: $failCount 개" -ForegroundColor Red
}
Write-Host ""
Write-Host "  생성된 이슈 목록:" -ForegroundColor White
Write-Host "  ─────────────────────────────────" -ForegroundColor Gray

$prIssues = @()
$noPrIssues = @()

for ($i = 0; $i -lt $createdKeys.Count; $i++) {
    $key = $createdKeys[$i]
    $issue = $issueData[$i]
    $hasPr = if ($issue.prNum) { "PR #$($issue.prNum)" } else { "PR 없음" }
    Write-Host "    $key  $($issue.summary)  [$hasPr]" -ForegroundColor Gray

    if ($issue.prNum) {
        $prIssues += $key
    } else {
        $noPrIssues += $key
    }
}

Write-Host ""
Write-Host "  ─────────────────────────────────" -ForegroundColor Gray
Write-Host ""
Write-Host "  reqcheck 테스트 방법:" -ForegroundColor Yellow
Write-Host ""
if ($prIssues.Count -gt 0) {
    Write-Host "    # PR URL이 있는 이슈 (전체 플로우 테스트)" -ForegroundColor Gray
    Write-Host "    reqcheck check $($prIssues[0])" -ForegroundColor White
    Write-Host "    reqcheck jira get $($prIssues[0])" -ForegroundColor White
}
if ($noPrIssues.Count -gt 0) {
    Write-Host ""
    Write-Host "    # PR URL이 없는 이슈 (에러 처리 테스트)" -ForegroundColor Gray
    Write-Host "    reqcheck jira get $($noPrIssues[0])" -ForegroundColor White
}
Write-Host ""
Write-Host "  이슈 삭제:" -ForegroundColor Yellow
Write-Host "    .\create_dummy_jira_tasks.ps1 -Cleanup" -ForegroundColor White
Write-Host ""
Write-Host "  이슈 목록 파일: $logFile" -ForegroundColor Gray
Write-Host ""
