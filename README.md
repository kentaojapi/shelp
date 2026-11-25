# shelp (shell help)

Describe what you want in natural language; shelp asks Claude (via Claude Code's
non-interactive mode, `claude -p`) for **one** shell command and puts it in your
**next prompt's input buffer**. Nothing is executed — review or edit it, then press Enter.

```
$ shelp 3日以上前に更新された .log ファイルを全部消したい
$ find . -type f -name '*.log' -mtime +2 -ok rm -- {} \;█   ← waiting in your prompt
```

## Requirements

- [Claude Code](https://code.claude.com/docs) installed, with `claude` on your `PATH`
- Logged in: run `claude` once and use `/login` (subscription or API key both work)
- `bash` (3.2+, runs the core script; the macOS system bash is fine)
- Interactive shell: zsh, fish, or bash 4.0+ (bash integration needs `READLINE_LINE`;
  on macOS use `brew install bash` if your login shell is bash)

## Installation

```bash
git clone <this repo> ~/shelp
# optional: put the core script on PATH
ln -sf ~/shelp/bin/shelp ~/.local/bin/shelp
```

Then load the shell integration in your rc file. `shelp init <shell>` prints the
integration code with the absolute path of the script baked in, so PATH is not required.

| Shell | Add to                       | Line                                       |
|-------|------------------------------|--------------------------------------------|
| zsh   | `~/.zshrc`                   | `eval "$(~/shelp/bin/shelp init zsh)"`     |
| bash  | `~/.bashrc`                  | `eval "$(~/shelp/bin/shelp init bash)"`    |
| fish  | `~/.config/fish/config.fish` | `~/shelp/bin/shelp init fish \| source`    |

Open a new shell (or `source` the rc file) afterwards.

## Usage

```bash
shelp find files larger than 100MB          # quotes are optional
shelp "ポート 8080 を使っているプロセスを調べる"
shelp ファイルを圧縮したい
shelp --help
shelp --version
```

- The command lands in the input buffer; press Enter to run it, or edit it first.
- While waiting, `thinking...` is shown on stderr.
- If the request can't be turned into a command (too ambiguous, not a shell task),
  the reason is printed on stderr and the buffer is left untouched.
- Errors (`claude` not installed, not logged in, timeout, network/API errors, empty response)
  are printed on stderr and the buffer is left untouched.

### How the command gets into the buffer

A child process cannot write to its parent shell's line editor, so `bin/shelp` only prints
the command and a thin shell function injects it:

- **zsh**: `print -z` pushes the command onto the buffer stack. `shelp` is aliased to
  `noglob shelp`, so unquoted `?` or `*` in the request are not glob-expanded.
- **bash**: Enter (`C-m` / `C-j`, in emacs, vi-insert and vi-command keymaps) is rebound to a
  macro that first runs a `bind -x` hook. If the line starts with `shelp <request>`, the hook
  generates the command and replaces `READLINE_LINE` with it instead of executing the line.
  Any other line is accepted as usual. The raw text is used, so unbalanced quotes such as
  `shelp don't delete hidden files` are fine. This may conflict with other tools that rebind
  Enter (e.g. ble.sh). When `shelp` runs outside of this hook (e.g. `foo; shelp ...` or in a
  script), it prints the command and adds it to history (press ↑).
- **fish**: `commandline -r`.

## Configuration

| Variable           | Default  | Description                                                   |
|--------------------|----------|---------------------------------------------------------------|
| `SHELP_MODEL`      | `haiku`  | Model passed to `claude --model` (alias or full model name)   |
| `SHELP_TIMEOUT`    | `30`     | Seconds to wait for Claude before giving up                   |
| `SHELP_CLAUDE_BIN` | `claude` | Path to the Claude Code executable                            |
| `SHELP_NO_SPINNER` | (unset)  | Set to `1` to hide the `thinking...` indicator                |

If you remap model aliases via `ANTHROPIC_DEFAULT_HAIKU_MODEL` in your shell environment, the
`haiku` alias follows it; set `SHELP_MODEL` to a full model name to avoid that.

## What gets sent to Claude

`bin/shelp` runs `claude -p` with everything not needed for one-shot generation disabled,
for speed and isolation:

```
claude -p --model haiku --system-prompt <prompt> --tools "" --max-turns 1 \
  --no-session-persistence --setting-sources "" --strict-mcp-config \
  --safe-mode --disable-slash-commands --output-format text -- <request>
```

It runs from a temporary directory, so no project `CLAUDE.md`, `.mcp.json` or settings are
loaded. The system prompt contains your OS, `uname -srm`, distribution, shell, and current
directory path (no file contents).

## Output cleanup

Claude's reply is sanitized before use (`shelp_sanitize` in `bin/shelp`):

- code fences: only the first fenced block is used
- leading/trailing whitespace, CRLF, a leading `$ ` prompt and wrapping backticks are removed
- `\` line continuations are joined into one line
- lead-in lines such as `Here is the command:` are skipped
- if several lines remain, **only the first command line is used**
- a reply consisting only of `# ...` comments is treated as "no command" (reason → stderr)

## Development

```
shelp/
├── bin/shelp                 # core script: claude -p call, sanitizing, `shelp init <shell>`
└── tests/test_sanitize.sh    # unit tests for the sanitizer
```

```bash
bash tests/test_sanitize.sh
```

## Uninstall

Remove the `shelp init` line from your rc file, and the symlink if you created one.
