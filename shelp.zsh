#!/usr/bin/env zsh
# shelp.zsh — natural language to shell command converter (zsh function with readline injection)
# Usage: shelp "list files in current directory"

function shelp() {
  if [[ $# -eq 0 ]]; then
    echo "Usage: shelp \"describe what you want to do\"" >&2
    return 1
  fi

  local model="${SHELP_MODEL:-openai/gpt-4o-mini}"
  local api_url="${SHELP_API_URL:-https://models.github.ai/inference/chat/completions}"

  # Resolve auth token
  local token="${GITHUB_TOKEN:-${GH_TOKEN:-}}"
  if [[ -z "$token" ]] && command -v gh &>/dev/null; then
    token=$(gh auth token 2>/dev/null) || true
  fi
  if [[ -z "$token" ]]; then
    echo "Error: Set GITHUB_TOKEN or run 'gh auth login'." >&2
    return 1
  fi

  local os_info=$(uname -s)
  local system_prompt="You are a shell command generator. Convert the user's natural language instruction into an immediately executable shell command.

Rules (strict):
1. Output only the command. No explanations, notes, or comments.
2. Do not use markdown. No code fences or backticks.
3. Output a single line. Chain multiple commands with &&.
4. No leading/trailing whitespace or newlines.
5. Do not include a \$ prompt symbol.

OS: ${os_info}
On macOS, prefer BSD-style commands (pbcopy, open, brew, etc.)."

  local user_input="$*"
  local json_payload cmd response error_msg

  json_payload=$(jq -n \
    --arg model "$model" \
    --arg system "$system_prompt" \
    --arg user "$user_input" \
    '{
      model: $model,
      messages: [
        { role: "system", content: $system },
        { role: "user", content: $user }
      ],
      max_tokens: 200,
      temperature: 0
    }')

  response=$(curl -sS -X POST "$api_url" \
    -H "Authorization: Bearer ${token}" \
    -H "Content-Type: application/json" \
    -d "$json_payload" 2>/dev/null)

  error_msg=$(echo "$response" | jq -r '.error.message // empty' 2>/dev/null)
  if [[ -n "$error_msg" ]]; then
    echo "Error: ${error_msg}" >&2
    return 1
  fi

  cmd=$(echo "$response" | jq -r '.choices[0].message.content // empty' 2>/dev/null)

  if [[ -z "$cmd" ]]; then
    echo "Error: Failed to generate a command." >&2
    return 1
  fi

  # Strip code fences and decorations
  cmd=$(echo "$cmd" | sed '/^```/d' | sed 's/^[$] //' | tr -d '\n' | xargs)

  if [[ -z "$cmd" ]]; then
    echo "Error: No valid command could be extracted." >&2
    return 1
  fi

  # Inject into readline buffer — just press Enter to execute
  print -z "$cmd"
}
