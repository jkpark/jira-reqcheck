package jira

import "testing"

// TestExtractTextSimple tests extracting plain text from a simple ADF document
func TestExtractTextSimple(t *testing.T) {
	doc := map[string]interface{}{
		"type": "doc",
		"content": []interface{}{
			map[string]interface{}{
				"type": "paragraph",
				"content": []interface{}{
					map[string]interface{}{
						"type": "text",
						"text": "Hello, World!",
					},
				},
			},
		},
	}

	result := ExtractText(doc)
	expected := "Hello, World!"

	if result != expected {
		t.Errorf("Expected %q, got %q", expected, result)
	}
}

// TestExtractTextMultipleParagraphs tests extracting text with multiple paragraphs
func TestExtractTextMultipleParagraphs(t *testing.T) {
	doc := map[string]interface{}{
		"type": "doc",
		"content": []interface{}{
			map[string]interface{}{
				"type": "paragraph",
				"content": []interface{}{
					map[string]interface{}{
						"type": "text",
						"text": "First paragraph",
					},
				},
			},
			map[string]interface{}{
				"type": "paragraph",
				"content": []interface{}{
					map[string]interface{}{
						"type": "text",
						"text": "Second paragraph",
					},
				},
			},
		},
	}

	result := ExtractText(doc)
	expected := "First paragraph\nSecond paragraph"

	if result != expected {
		t.Errorf("Expected %q, got %q", expected, result)
	}
}

// TestExtractTextWithHardBreak tests extracting text with hard breaks
func TestExtractTextWithHardBreak(t *testing.T) {
	doc := map[string]interface{}{
		"type": "doc",
		"content": []interface{}{
			map[string]interface{}{
				"type": "paragraph",
				"content": []interface{}{
					map[string]interface{}{
						"type": "text",
						"text": "Line 1",
					},
					map[string]interface{}{
						"type": "hardBreak",
					},
					map[string]interface{}{
						"type": "text",
						"text": "Line 2",
					},
				},
			},
		},
	}

	result := ExtractText(doc)
	expected := "Line 1\nLine 2"

	if result != expected {
		t.Errorf("Expected %q, got %q", expected, result)
	}
}

// TestExtractTextNil tests extracting text from nil input
func TestExtractTextNil(t *testing.T) {
	result := ExtractText(nil)
	expected := ""

	if result != expected {
		t.Errorf("Expected %q, got %q", expected, result)
	}
}

// TestExtractTextComplex tests extracting text from a complex ADF document
func TestExtractTextComplex(t *testing.T) {
	doc := map[string]interface{}{
		"type": "doc",
		"content": []interface{}{
			map[string]interface{}{
				"type": "paragraph",
				"content": []interface{}{
					map[string]interface{}{
						"type": "text",
						"text": "This is ",
					},
					map[string]interface{}{
						"type": "text",
						"text": "bold text",
						"marks": []interface{}{
							map[string]interface{}{
								"type": "strong",
							},
						},
					},
					map[string]interface{}{
						"type": "text",
						"text": ".",
					},
				},
			},
			map[string]interface{}{
				"type": "paragraph",
				"content": []interface{}{
					map[string]interface{}{
						"type": "text",
						"text": "Another paragraph.",
					},
				},
			},
		},
	}

	result := ExtractText(doc)
	expected := "This is bold text.\nAnother paragraph."

	if result != expected {
		t.Errorf("Expected %q, got %q", expected, result)
	}
}
