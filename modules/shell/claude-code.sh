token_file="@tokenFile@"
if [[ -s "$token_file" ]]; then
  CLAUDE_CODE_OAUTH_TOKEN="$(<"$token_file")"
  export CLAUDE_CODE_OAUTH_TOKEN
else
  unset CLAUDE_CODE_OAUTH_TOKEN
fi
unset token_file
