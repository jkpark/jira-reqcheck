package jira

import (
	"encoding/base64"
	"encoding/json"
	"fmt"
	"io/ioutil"
	"net/http"
	"net/url"
	"strings"
	"time"

	"github.com/yourorg/reqcheck/internal/config"
)

// GetIssue retrieves a Jira issue by key from Jira Cloud REST API
func GetIssue(cfg *config.Config, key string) (*JiraIssue, error) {
	// Construct the API URL
	url := fmt.Sprintf("%s/rest/api/3/issue/%s?fields=summary,description,comment",
		strings.TrimRight(cfg.JiraBaseUrl, "/"), key)

	// Create HTTP request
	req, err := http.NewRequest("GET", url, nil)
	if err != nil {
		return nil, fmt.Errorf("failed to create request: %w", err)
	}

	// Set up Basic Authentication
	auth := base64.StdEncoding.EncodeToString([]byte(
		fmt.Sprintf("%s:%s", cfg.JiraEmail, cfg.JiraApiToken),
	))
	req.Header.Set("Authorization", "Basic "+auth)
	req.Header.Set("Accept", "application/json")

	// Create HTTP client with 30-second timeout
	client := &http.Client{
		Timeout: 30 * time.Second,
	}

	// Execute the request
	resp, err := client.Do(req)
	if err != nil {
		return nil, fmt.Errorf("failed to call Jira API: %w", err)
	}
	defer resp.Body.Close()

	// Handle HTTP status codes
	switch resp.StatusCode {
	case http.StatusUnauthorized:
		return nil, fmt.Errorf("Jira 인증 실패: 이메일과 API 토큰을 확인하세요")
	case http.StatusForbidden:
		return nil, fmt.Errorf("Jira 접근 권한이 없습니다")
	case http.StatusNotFound:
		return nil, fmt.Errorf("이슈를 찾을 수 없습니다: %s", key)
	case http.StatusOK:
		// Success - continue processing
	default:
		return nil, fmt.Errorf("Jira API 오류: HTTP %d", resp.StatusCode)
	}

	// Read response body
	body, err := ioutil.ReadAll(resp.Body)
	if err != nil {
		return nil, fmt.Errorf("failed to read response body: %w", err)
	}

	// Parse JSON response
	var issue JiraIssue
	if err := json.Unmarshal(body, &issue); err != nil {
		return nil, fmt.Errorf("failed to parse JSON response: %w", err)
	}

	return &issue, nil
}

// SearchIssues searches for Jira issues using JQL
func SearchIssues(cfg *config.Config, jql string) ([]JiraIssue, error) {
	// Construct the API URL with JQL parameter
	queryParams := url.Values{}
	queryParams.Set("jql", jql)
	queryParams.Set("fields", "summary,status")

	apiURL := fmt.Sprintf("%s/rest/api/3/search?%s",
		strings.TrimRight(cfg.JiraBaseUrl, "/"),
		queryParams.Encode())

	// Create HTTP request
	req, err := http.NewRequest("GET", apiURL, nil)
	if err != nil {
		return nil, fmt.Errorf("failed to create request: %w", err)
	}

	// Set up Basic Authentication
	auth := base64.StdEncoding.EncodeToString([]byte(
		fmt.Sprintf("%s:%s", cfg.JiraEmail, cfg.JiraApiToken),
	))
	req.Header.Set("Authorization", "Basic "+auth)
	req.Header.Set("Accept", "application/json")

	// Create HTTP client with 30-second timeout
	client := &http.Client{
		Timeout: 30 * time.Second,
	}

	// Execute the request
	resp, err := client.Do(req)
	if err != nil {
		return nil, fmt.Errorf("failed to call Jira API: %w", err)
	}
	defer resp.Body.Close()

	// Handle HTTP status codes
	switch resp.StatusCode {
	case http.StatusUnauthorized:
		return nil, fmt.Errorf("Jira 인증 실패: 이메일과 API 토큰을 확인하세요")
	case http.StatusForbidden:
		return nil, fmt.Errorf("Jira 접근 권한이 없습니다")
	case http.StatusOK:
		// Success - continue processing
	default:
		return nil, fmt.Errorf("Jira API 오류: HTTP %d", resp.StatusCode)
	}

	// Read response body
	body, err := ioutil.ReadAll(resp.Body)
	if err != nil {
		return nil, fmt.Errorf("failed to read response body: %w", err)
	}

	// Parse JSON response
	var results SearchResults
	if err := json.Unmarshal(body, &results); err != nil {
		return nil, fmt.Errorf("failed to parse JSON response: %w", err)
	}

	return results.Issues, nil
}
