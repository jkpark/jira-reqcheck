package jira

// JiraIssue represents a Jira issue response
type JiraIssue struct {
	Key    string      `json:"key"`
	Fields IssueFields `json:"fields"`
}

// IssueFields represents the fields of a Jira issue
type IssueFields struct {
	Summary     string      `json:"summary"`
	Description interface{} `json:"description"` // Atlassian Document Format (ADF)
	Comment     CommentList `json:"comment"`
}

// CommentList represents the comment list in a Jira issue
type CommentList struct {
	Comments []Comment `json:"comments"`
}

// Comment represents a single comment
type Comment struct {
	Body    interface{} `json:"body"` // Atlassian Document Format (ADF)
	Author  Author      `json:"author"`
	Created string      `json:"created"`
}

// Author represents the author of a comment
type Author struct {
	DisplayName string `json:"displayName"`
}

// SearchResults represents the response from a Jira search API
type SearchResults struct {
	Issues []JiraIssue `json:"issues"`
	Total  int         `json:"total"`
}
