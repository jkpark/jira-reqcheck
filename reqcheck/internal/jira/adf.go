package jira

import "strings"

// ExtractText recursively extracts plain text from Atlassian Document Format (ADF)
// ADF is a JSON tree structure where actual text is in nodes with type="text"
func ExtractText(doc interface{}) string {
	if doc == nil {
		return ""
	}

	var result strings.Builder
	extractTextRecursive(doc, &result)
	return strings.TrimSpace(result.String())
}

// extractTextRecursive is a recursive helper function for ExtractText
func extractTextRecursive(doc interface{}, result *strings.Builder) {
	m, ok := doc.(map[string]interface{})
	if !ok {
		return
	}

	// Get the type of this node
	nodeType, _ := m["type"].(string)

	// Handle different node types
	switch nodeType {
	case "text":
		// Extract text from "text" field
		if text, ok := m["text"].(string); ok {
			result.WriteString(text)
		}

	case "paragraph":
		// Add newline before paragraph (except at the start)
		if result.Len() > 0 {
			result.WriteString("\n")
		}
		// Process content array
		if content, ok := m["content"].([]interface{}); ok {
			for _, item := range content {
				extractTextRecursive(item, result)
			}
		}

	case "hardBreak":
		// Add newline for hard break
		result.WriteString("\n")

	default:
		// For other node types, try to process content array
		if content, ok := m["content"].([]interface{}); ok {
			for _, item := range content {
				extractTextRecursive(item, result)
			}
		}
	}
}
