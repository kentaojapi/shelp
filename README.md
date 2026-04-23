# shelp (shell help)

Convert natural language into shell commands. Just press Enter to execute.

Uses the GitHub Models API (`gpt-4o-mini`) for fast (~0.5–1s) command suggestions.

## Demo

```
$ shelp "find files larger than 100MB and show their sizes in human-readable format"
$ find . -type f -size +100M -exec du -sh {} \;   ← injected into readline buffer. Press Enter to run.
```

## Prerequisites

- [GitHub CLI](https://cli.github.com/) installed and authenticated (`gh auth login`)
  - Or set the `GITHUB_TOKEN` environment variable
- `jq` installed (`brew install jq`)
- zsh (default on macOS) or fish

## Installation

### zsh

```bash
# 1. Add bin/shelp to PATH
ln -sf /path/to/shelp/bin/shelp /usr/local/bin/shelp

# 2. Load zsh function (add to ~/.zshrc)
echo 'source /path/to/shelp/shelp.zsh' >> ~/.zshrc
source ~/.zshrc
```

### fish

```bash
# Load fish function (add to ~/.config/fish/config.fish)
echo 'source /path/to/shelp/shelp.fish' >> ~/.config/fish/config.fish
source ~/.config/fish/config.fish
```

Or copy/symlink directly into the fish functions directory:

```bash
ln -sf /path/to/shelp/shelp.fish ~/.config/fish/functions/shelp.fish
```

## Usage

```bash
# Basics
shelp "list files in current directory"

# Development
shelp "show last 5 commits in this repo"
shelp "find ts files excluding node_modules"

# System administration
shelp "find the process using port 8080"
shelp "list running Docker containers"

# File operations
shelp "find files modified in the last 3 days"
shelp "copy README contents to clipboard"
```

The suggested command is injected into the readline buffer.
Review it and press **Enter** to execute, or edit it as needed.

## Structure

```
shelp/
├── README.md
├── bin/
│   └── shelp          # Standalone script (PATH-accessible)
├── shelp.zsh          # zsh function (readline injection)
└── shelp.fish         # fish function (commandline injection)
```

## Customization

### Change model

```bash
export SHELP_MODEL="openai/gpt-4o"  # Use a higher-quality model
```

### Change API endpoint

```bash
export SHELP_API_URL="https://api.openai.com/v1/chat/completions"  # Use OpenAI directly
```

## Uninstall

```bash
rm /usr/local/bin/shelp
# zsh: Remove the shelp source line from ~/.zshrc
# fish: Remove the shelp source line from ~/.config/fish/config.fish
#       Or: rm ~/.config/fish/functions/shelp.fish
```

## License

MIT
