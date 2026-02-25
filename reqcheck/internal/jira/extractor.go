package jira

import (
	"regexp"
	"sort"
)

// ExtractPRURLs extracts GitHub PR URLs from a Jira issue
// It searches in both the description and all comments
func ExtractPRURLs(issue *JiraIssue) []string {
	if issue == nil {
		return []string{}
	}

	// Pattern to match GitHub PR URLs: https://github.com/.../pull/[0-9]+
	prPattern := regexp.MustCompile(`https://github\.com/[^/]+/[^/]+/pull/\d+`)

	// Map to track unique URLs (URL -> bool)
	urlMap := make(map[string]bool)

	// Extract from description
	if issue.Fields.Description != nil {
		descText := ExtractText(issue.Fields.Description)
		for _, url := range prPattern.FindAllString(descText, -1) {
			urlMap[url] = true
		}
	}

	// Extract from comments
	for _, comment := range issue.Fields.Comment.Comments {
		if comment.Body != nil {
			commentText := ExtractText(comment.Body)
			for _, url := range prPattern.FindAllString(commentText, -1) {
				urlMap[url] = true
			}
		}
	}

	// Convert map to slice
	var urls []string
	for url := range urlMap {
		urls = append(urls, url)
	}

	// Sort in reverse order (latest PR first)
	sort.Sort(sort.Reverse(sort.StringSlice(urls)))

	return urls
}
