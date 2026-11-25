#!/usr/bin/env bash
# Unit tests for shelp_sanitize. Run: bash tests/test_sanitize.sh
set -u
cd "$(dirname "$0")/.." || exit 1
# shellcheck source=../bin/shelp
source bin/shelp

pass=0 fail=0

# expect <name> <input> <expected-output>   (expects exit 0)
expect() {
  local name=$1 input=$2 want=$3 got
  if got=$(printf '%s' "$input" | shelp_sanitize) && [[ $got == "$want" ]]; then
    pass=$((pass + 1))
  else
    fail=$((fail + 1))
    printf 'FAIL: %s\n  input:    %q\n  expected: %q\n  got:      %q\n' "$name" "$input" "$want" "$got"
  fi
}

# expect_empty <name> <input>   (expects non-zero exit, no output)
expect_empty() {
  local name=$1 input=$2 got
  if got=$(printf '%s' "$input" | shelp_sanitize); then
    fail=$((fail + 1))
    printf 'FAIL: %s\n  expected failure, got: %q\n' "$name" "$got"
  else
    pass=$((pass + 1))
  fi
}

expect "plain"                 'ls -la'                                   'ls -la'
expect "trailing newline"      $'ls -la\n'                                'ls -la'
expect "surrounding spaces"    $'  \n  ls -la  \n\n'                      'ls -la'
expect "CRLF"                  $'ls -la\r\n'                              'ls -la'
expect "dollar prompt"         '$ git status'                             'git status'
expect "backticks"             '`du -sh *`'                               'du -sh *'
expect "fence with lang"       $'```bash\nfind . -name "*.log" -mtime +3\n```' 'find . -name "*.log" -mtime +3'
expect "fence no lang"         $'```\necho hi\n```'                       'echo hi'
expect "fence + dollar"        $'```sh\n$ echo hi\n```'                   'echo hi'
expect "prose around fence"    $'Here you go:\n```bash\nls\n```\nThis lists files.' 'ls'
expect "only first fence"      $'```\nfirst\n```\n```\nsecond\n```'       'first'
expect "multi-line: first cmd" $'ls -la\nThis lists all files.'           'ls -la'
expect "lead-in colon"         $'Here is the command:\ndf -h'             'df -h'
expect "japanese lead-in"     $'以下のコマンドです：\ndf -h'              'df -h'
expect "colon cmd kept"        $'echo a:\nls'                             'echo a:'
expect "comment then cmd"      $'# list files\nls'                        'ls'
expect "decline comment"       '# このリクエストはコマンドにできません'      '# このリクエストはコマンドにできません'
expect "continuation"          $'tar -czf out.tgz \\\n  dir1 \\\n  dir2' 'tar -czf out.tgz dir1 dir2'
expect "pipes kept"            'ps aux | grep -i node | awk '"'"'{print $2}'"'"'' 'ps aux | grep -i node | awk '"'"'{print $2}'"'"''
expect "inner backticks kept"  'echo `date`'                              'echo `date`'
expect "dollar not prompt"     '$HOME/bin/tool --x'                       '$HOME/bin/tool --x'
expect "japanese"              'find . -name "*報告*"'                    'find . -name "*報告*"'
expect "escaped backslash end" 'printf "%s\\\\"'                          'printf "%s\\\\"'

expect_empty "empty"           ''
expect_empty "whitespace only" $'  \n\t\n'
expect_empty "empty fence"     $'```\n```'

printf '%d passed, %d failed\n' "$pass" "$fail"
(( fail == 0 ))
