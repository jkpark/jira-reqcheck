package cmd

import (
	"fmt"
	"os"

	"github.com/spf13/cobra"
)

var rootCmd = &cobra.Command{
	Use:   "reqcheck",
	Short: "A CLI tool for requirement checking",
	Long:  `reqcheck is a CLI tool to check requirements from Jira and GitHub PRs.`,
}

var jiraCmd = &cobra.Command{
	Use:   "jira",
	Short: "Manage Jira integration",
	Run: func(cmd *cobra.Command, args []string) {
		fmt.Println("해당 기능은 아직 구현 중입니다.")
	},
}

var prCmd = &cobra.Command{
	Use:   "pr",
	Short: "Manage PR checking",
	Run: func(cmd *cobra.Command, args []string) {
		fmt.Println("해당 기능은 아직 구현 중입니다.")
	},
}

var checkCmd = &cobra.Command{
	Use:   "check",
	Short: "Check requirements",
	Run: func(cmd *cobra.Command, args []string) {
		fmt.Println("해당 기능은 아직 구현 중입니다.")
	},
}

func init() {
	rootCmd.AddCommand(jiraCmd)
	rootCmd.AddCommand(prCmd)
	rootCmd.AddCommand(checkCmd)
}

func Execute() {
	if err := rootCmd.Execute(); err != nil {
		fmt.Fprintf(os.Stderr, "Error: %v\n", err)
		os.Exit(1)
	}
}
