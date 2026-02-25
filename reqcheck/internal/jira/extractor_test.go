package jira

import "testing"

// TestExtractPRURLsNil tests extracting PR URLs from nil issue
func TestExtractPRURLsNil(t *testing.T) {
	result := ExtractPRURLs(nil)
	if len(result) > 0 {
		t.Errorf("Expected empty slice, got %v", result)
	}
}

// TestExtractPRURLsFromDescription tests extracting PR URLs from description
func TestExtractPRURLsFromDescription(t *testing.T) {
	issue := &JiraIssue{
		Key: "TEST-1",
		Fields: IssueFields{
			Summary: "Test Issue",
			Description: map[string]interface{}{
				"type": "doc",
				"content": []interface{}{
					map[string]interface{}{
						"type": "paragraph",
						"content": []interface{}{
							map[string]interface{}{
								"type": "text",
								"text": "Related to https://github.com/org/repo/pull/123",
							},
						},
					},
				},
			},
			Comment: CommentList{
				Comments: []Comment{},
			},
		},
	}

	result := ExtractPRURLs(issue)
	if len(result) != 1 {
		t.Errorf("Expected 1 URL, got %d", len(result))
	}
	if len(result) > 0 && result[0] != "https://github.com/org/repo/pull/123" {
		t.Errorf("Expected https://github.com/org/repo/pull/123, got %s", result[0])
	}
}

// TestExtractPRURLsFromComments tests extracting PR URLs from comments
func TestExtractPRURLsFromComments(t *testing.T) {
	issue := &JiraIssue{
		Key: "TEST-2",
		Fields: IssueFields{
			Summary: "Test Issue",
			Description: map[string]interface{}{
				"type":    "doc",
				"content": []interface{}{},
			},
			Comment: CommentList{
				Comments: []Comment{
					{
						Body: map[string]interface{}{
							"type": "doc",
							"content": []interface{}{
								map[string]interface{}{
									"type": "paragraph",
									"content": []interface{}{
										map[string]interface{}{
											"type": "text",
											"text": "Fixed in https://github.com/org/repo/pull/456",
										},
									},
								},
							},
						},
						Author: Author{
							DisplayName: "John Doe",
						},
						Created: "2024-01-01T00:00:00.000+0000",
					},
				},
			},
		},
	}

	result := ExtractPRURLs(issue)
	if len(result) != 1 {
		t.Errorf("Expected 1 URL, got %d", len(result))
	}
	if len(result) > 0 && result[0] != "https://github.com/org/repo/pull/456" {
		t.Errorf("Expected https://github.com/org/repo/pull/456, got %s", result[0])
	}
}

// TestExtractPRURLsDeduplicate tests deduplication of PR URLs
func TestExtractPRURLsDeduplicate(t *testing.T) {
	issue := &JiraIssue{
		Key: "TEST-3",
		Fields: IssueFields{
			Summary: "Test Issue",
			Description: map[string]interface{}{
				"type": "doc",
				"content": []interface{}{
					map[string]interface{}{
						"type": "paragraph",
						"content": []interface{}{
							map[string]interface{}{
								"type": "text",
								"text": "Related to https://github.com/org/repo/pull/789",
							},
						},
					},
				},
			},
			Comment: CommentList{
				Comments: []Comment{
					{
						Body: map[string]interface{}{
							"type": "doc",
							"content": []interface{}{
								map[string]interface{}{
									"type": "paragraph",
									"content": []interface{}{
										map[string]interface{}{
											"type": "text",
											"text": "Same PR: https://github.com/org/repo/pull/789",
										},
									},
								},
							},
						},
						Author:  Author{DisplayName: "Jane Doe"},
						Created: "2024-01-02T00:00:00.000+0000",
					},
				},
			},
		},
	}

	result := ExtractPRURLs(issue)
	if len(result) != 1 {
		t.Errorf("Expected 1 unique URL, got %d: %v", len(result), result)
	}
}

// TestExtractPRURLsMultiple tests extracting multiple PR URLs in reverse order
func TestExtractPRURLsMultiple(t *testing.T) {
	issue := &JiraIssue{
		Key: "TEST-4",
		Fields: IssueFields{
			Summary: "Test Issue",
			Description: map[string]interface{}{
				"type": "doc",
				"content": []interface{}{
					map[string]interface{}{
						"type": "paragraph",
						"content": []interface{}{
							map[string]interface{}{
								"type": "text",
								"text": "https://github.com/org/repo/pull/111 and https://github.com/org/repo/pull/222",
							},
						},
					},
				},
			},
			Comment: CommentList{
				Comments: []Comment{},
			},
		},
	}

	result := ExtractPRURLs(issue)
	if len(result) != 2 {
		t.Errorf("Expected 2 URLs, got %d", len(result))
	}
	// URLs should be in reverse order (latest first)
	if len(result) >= 2 && result[0] != "https://github.com/org/repo/pull/222" {
		t.Errorf("Expected first URL to be https://github.com/org/repo/pull/222, got %s", result[0])
	}
	if len(result) >= 2 && result[1] != "https://github.com/org/repo/pull/111" {
		t.Errorf("Expected second URL to be https://github.com/org/repo/pull/111, got %s", result[1])
	}
}
