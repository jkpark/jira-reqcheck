package config

import (
	"encoding/json"
	"errors"
	"fmt"
	"io/ioutil"
	"os"
	"path/filepath"
)

type Config struct {
	JiraBaseUrl  string `json:"jiraBaseUrl"`
	JiraEmail    string `json:"jiraEmail"`
	JiraApiToken string `json:"jiraApiToken"`
	GithubPat    string `json:"githubPat"`
	ModelId      string `json:"modelId"`
}

// GetConfigPath returns the path to the config file
func GetConfigPath() (string, error) {
	userProfile, exists := os.LookupEnv("USERPROFILE")
	if !exists {
		return "", errors.New("USERPROFILE environment variable not set")
	}

	configDir := filepath.Join(userProfile, ".reqcheck")
	configPath := filepath.Join(configDir, "config.json")
	return configPath, nil
}

// Load reads the config from $USERPROFILE\.reqcheck\config.json
func Load() (*Config, error) {
	configPath, err := GetConfigPath()
	if err != nil {
		return nil, err
	}

	data, err := ioutil.ReadFile(configPath)
	if err != nil {
		if os.IsNotExist(err) {
			return nil, errors.New("reqcheck init 을 먼저 실행하세요")
		}
		return nil, err
	}

	var cfg Config
	if err := json.Unmarshal(data, &cfg); err != nil {
		return nil, fmt.Errorf("failed to parse config file: %w", err)
	}

	return &cfg, nil
}

// Save saves the config to $USERPROFILE\.reqcheck\config.json
func Save(cfg *Config) error {
	configPath, err := GetConfigPath()
	if err != nil {
		return err
	}

	// Create directory if it doesn't exist
	configDir := filepath.Dir(configPath)
	if err := os.MkdirAll(configDir, 0700); err != nil {
		return fmt.Errorf("failed to create config directory: %w", err)
	}

	// Marshal config to JSON
	data, err := json.MarshalIndent(cfg, "", "  ")
	if err != nil {
		return fmt.Errorf("failed to marshal config: %w", err)
	}

	// Write to file with 0600 permissions (owner read/write only)
	if err := ioutil.WriteFile(configPath, data, 0600); err != nil {
		return fmt.Errorf("failed to write config file: %w", err)
	}

	return nil
}
