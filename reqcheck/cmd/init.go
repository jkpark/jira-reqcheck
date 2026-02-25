package cmd

import (
	"bufio"
	"fmt"
	"os"
	"strings"

	"github.com/spf13/cobra"
	"github.com/yourorg/reqcheck/internal/config"
	"golang.org/x/term"
)

// readPasswordWithReader tries to read a password with masking on terminal.
// Falls back to plain text input from reader if not connected to a terminal.
func readPasswordWithReader(reader *bufio.Reader) string {
	fd := int(os.Stdin.Fd())

	// Try to read with terminal echo disabled
	password, err := term.ReadPassword(fd)
	if err == nil {
		fmt.Println() // Print newline after hidden input
		return string(password)
	}

	// Fall back to plain text input from reader
	line, _ := reader.ReadString('\n')
	return line
}

var initCmdImpl = &cobra.Command{
	Use:   "init",
	Short: "Initialize reqcheck configuration",
	Run: func(cmd *cobra.Command, args []string) {
		// Create a new config with default values
		cfg := &config.Config{}

		// Helper function to read input from stdin
		reader := bufio.NewReader(os.Stdin)

		// 1. Jira Base URL
		fmt.Print("Jira Base URL (예: https://yourorg.atlassian.net): ")
		jiraBaseUrl, _ := reader.ReadString('\n')
		cfg.JiraBaseUrl = strings.TrimSpace(jiraBaseUrl)

		// 2. Jira Email
		fmt.Print("Jira 이메일: ")
		jiraEmail, _ := reader.ReadString('\n')
		cfg.JiraEmail = strings.TrimSpace(jiraEmail)

		// 3. Jira API Token (hidden input if terminal, plain if piped)
		fmt.Print("Jira API 토큰: ")
		jiraToken := readPasswordWithReader(reader)
		cfg.JiraApiToken = strings.TrimSpace(jiraToken)

		// 4. GitHub PAT (hidden input if terminal, plain if piped)
		fmt.Print("GitHub PAT: ")
		githubPat := readPasswordWithReader(reader)
		cfg.GithubPat = strings.TrimSpace(githubPat)

		// 5. Model ID (with default value)
		fmt.Print("모델 ID [openai/gpt-4.1]: ")
		modelId, _ := reader.ReadString('\n')
		modelIdTrimmed := strings.TrimSpace(modelId)
		if modelIdTrimmed == "" {
			cfg.ModelId = "openai/gpt-4.1"
		} else {
			cfg.ModelId = modelIdTrimmed
		}

		// Save the config
		if err := config.Save(cfg); err != nil {
			fmt.Fprintf(os.Stderr, "Error saving config: %v\n", err)
			os.Exit(1)
		}

		// Success message
		configPath, _ := config.GetConfigPath()
		fmt.Printf("설정이 저장되었습니다: %s\n", configPath)
	},
}

func init() {
	rootCmd.AddCommand(initCmdImpl)
}
