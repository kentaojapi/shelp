# shelp.fish — natural language to shell command converter (fish function with commandline injection)
# Usage: shelp "list files in current directory"

function shelp
    if test (count $argv) -eq 0
        echo "Usage: shelp \"describe what you want to do\"" >&2
        return 1
    end

    if set -q SHELP_MODEL
        set model $SHELP_MODEL
    else
        set model "openai/gpt-4o-mini"
    end

    if set -q SHELP_API_URL
        set api_url $SHELP_API_URL
    else
        set api_url "https://models.github.ai/inference/chat/completions"
    end

    # Resolve auth token
    set token ""
    if set -q GITHUB_TOKEN; and test -n "$GITHUB_TOKEN"
        set token $GITHUB_TOKEN
    else if set -q GH_TOKEN; and test -n "$GH_TOKEN"
        set token $GH_TOKEN
    else if command -q gh
        set token (gh auth token 2>/dev/null)
    end

    if test -z "$token"
        echo "Error: Set GITHUB_TOKEN or run 'gh auth login'." >&2
        return 1
    end

    set os_info (uname -s)
    set system_prompt "You are a shell command generator. Convert the user's natural language instruction into an immediately executable shell command.

Rules (strict):
1. Output only the command. No explanations, notes, or comments.
2. Do not use markdown. No code fences or backticks.
3. Output a single line. Chain multiple commands with &&.
4. No leading/trailing whitespace or newlines.
5. Do not include a \$ prompt symbol.

OS: $os_info
On macOS, prefer BSD-style commands (pbcopy, open, brew, etc.)."

    set user_input (string join " " $argv)

    set json_payload (jq -n \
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

    set response (curl -sS -X POST "$api_url" \
        -H "Authorization: Bearer $token" \
        -H "Content-Type: application/json" \
        -d "$json_payload" 2>/dev/null)

    set error_msg (echo "$response" | jq -r '.error.message // empty' 2>/dev/null)
    if test -n "$error_msg"
        echo "Error: $error_msg" >&2
        return 1
    end

    set cmd (echo "$response" | jq -r '.choices[0].message.content // empty' 2>/dev/null)

    if test -z "$cmd"
        echo "Error: Failed to generate a command." >&2
        return 1
    end

    # Strip code fences and decorations
    set cmd (echo "$cmd" | sed '/^```/d' | sed 's/^[$] //' | tr -d '\n' | string trim)

    if test -z "$cmd"
        echo "Error: No valid command could be extracted." >&2
        return 1
    end

    # Inject into commandline buffer — just press Enter to execute
    commandline -- $cmd
end
