package cmd

import (
	"fmt"
	"os"

	"github.com/spf13/cobra"
	"github.com/yourorg/reqcheck/internal/config"
	"github.com/yourorg/reqcheck/internal/jira"
)

var getCmd = &cobra.Command{
	Use:   "get [KEY]",
	Short: "Get a Jira issue by key",
	Args:  cobra.ExactArgs(1),
	Run: func(cmd *cobra.Command, args []string) {
		key := args[0]

		// Load config
		cfg, err := config.Load()
		if err != nil {
			fmt.Fprintf(os.Stderr, "Error: %v\n", err)
			os.Exit(1)
		}

		// Get issue
		issue, err := jira.GetIssue(cfg, key)
		if err != nil {
			fmt.Fprintf(os.Stderr, "Error: %v\n", err)
			os.Exit(1)
		}

		// Print issue info
		fmt.Printf("=== %s ===\n", issue.Key)
		fmt.Printf("제목: %s\n", issue.Fields.Summary)

		// Extract and print description (max 300 chars)
		descText := jira.ExtractText(issue.Fields.Description)
		if len(descText) > 300 {
			fmt.Printf("설명: %s...\n", descText[:300])
		} else {
			fmt.Printf("설명: %s\n", descText)
		}

		// Extract and print PR URLs
		urls := jira.ExtractPRURLs(issue)
		if len(urls) > 0 {
			fmt.Println("\n발견된 PR URL:")
			for i, url := range urls {
				fmt.Printf("  %d. %s\n", i+1, url)
			}
		} else {
			fmt.Println("\nPR URL을 찾지 못했습니다.")
		}
	},
}

var searchCmd = &cobra.Command{
	Use:   "search [JQL]",
	Short: "Search Jira issues",
	Args:  cobra.ExactArgs(1),
	Run: func(cmd *cobra.Command, args []string) {
		jql := args[0]

		// Load config
		cfg, err := config.Load()
		if err != nil {
			fmt.Fprintf(os.Stderr, "Error: %v\n", err)
			os.Exit(1)
		}

		// Search issues
		results, err := jira.SearchIssues(cfg, jql)
		if err != nil {
			fmt.Fprintf(os.Stderr, "Error: %v\n", err)
			os.Exit(1)
		}

		// Print results
		if len(results) == 0 {
			fmt.Println("결과를 찾을 수 없습니다.")
			return
		}

		for i, issue := range results {
			fmt.Printf("%d. %s - %s\n", i+1, issue.Key, issue.Fields.Summary)
		}
	},
}

func init() {
	JiraCmd.AddCommand(getCmd)
	JiraCmd.AddCommand(searchCmd)
}
