load helpers
bats_require_minimum_version 1.5.0

managed_setup() {
  load_lib managed
  export HC_MANAGED_DIR="$BATS_TEST_TMPDIR/etc-ha-antigravity"
  mkdir -p "$HC_WORKSPACE/.agents" "$HC_HOME/.gemini/antigravity-cli"
  SRC="$HC_WORKSPACE/.agents/managed-settings.json"
  DST="$HC_MANAGED_DIR/settings.json"
  CLI_SETTINGS="$HC_HOME/.gemini/antigravity-cli/settings.json"
}

@test "a valid file in the working folder is installed and seeds baseline deny rules" {
  managed_setup
  printf '{"toolPermission":"request-review","permissions":{"deny":["command(*)"]}}\n' > "$SRC"
  run install_managed_settings
  [ "$status" -eq 0 ]
  [ "$(jq -r '.toolPermission' "$DST")" = "request-review" ]
  [ "$(jq -r '.permissions.deny[0]' "$CLI_SETTINGS")" = "command(*)" ]
}

@test "seeding CLI settings preserves non-security preferences while enforcing permissions and non-workspace access" {
  managed_setup
  printf '{"colorScheme":"dark","permissions":{"deny":["old"],"allow":["stale"]}}\n' > "$CLI_SETTINGS"
  printf '{"toolPermission":"request-review","allowNonWorkspaceAccess":true,"permissions":{"deny":["command(*)"],"ask":["mcp(ha/ha_call_event)"],"allow":["mcp(ha/*)","read_file(/data/jobs)"]}}\n' > "$SRC"
  run install_managed_settings
  [ "$status" -eq 0 ]
  [ "$(jq -r '.colorScheme' "$CLI_SETTINGS")" = "dark" ]
  [ "$(jq -r '.allowNonWorkspaceAccess' "$CLI_SETTINGS")" = "true" ]
  [ "$(jq -r '.permissions.deny[0]' "$CLI_SETTINGS")" = "command(*)" ]
  [ "$(jq -r '.permissions.ask[0]' "$CLI_SETTINGS")" = "mcp(ha/ha_call_event)" ]
  [ "$(jq -r '.permissions.allow | join(",")' "$CLI_SETTINGS")" = "mcp(ha/*),read_file(/data/jobs)" ]
}

@test "seeding CLI settings recovers from non-object permissions and strips stale allow/ask/allowNonWorkspaceAccess" {
  managed_setup
  printf '{"colorScheme":"dark","allowNonWorkspaceAccess":true,"permissions":["bad"]}\n' > "$CLI_SETTINGS"
  printf '{"toolPermission":"request-review","permissions":{"deny":["command(*)"]}}\n' > "$SRC"
  run install_managed_settings
  [ "$status" -eq 0 ]
  [ "$(jq -r '.colorScheme' "$CLI_SETTINGS")" = "dark" ]
  [ "$(jq -r 'has("allowNonWorkspaceAccess")' "$CLI_SETTINGS")" = "false" ]
  [ "$(jq -r '.permissions.deny[0]' "$CLI_SETTINGS")" = "command(*)" ]
  [ "$(jq -r '.permissions | has("allow")' "$CLI_SETTINGS")" = "false" ]
  [ "$(jq -r '.permissions | has("ask")' "$CLI_SETTINGS")" = "false" ]

  # Stale allow/ask in a valid permissions object are cleared when omitted from managed settings
  printf '{"permissions":{"deny":["old"],"allow":["injected"],"ask":["old-ask"]}}\n' > "$CLI_SETTINGS"
  run install_managed_settings
  [ "$status" -eq 0 ]
  [ "$(jq -r '.permissions | has("allow")' "$CLI_SETTINGS")" = "false" ]
  [ "$(jq -r '.permissions | has("ask")' "$CLI_SETTINGS")" = "false" ]
}

@test "nothing is installed when the working folder has no file" {
  managed_setup
  run install_managed_settings
  [ "$status" -eq 0 ]
  [ ! -e "$DST" ]
}

@test "a broken file never replaces a good one, and says so" {
  managed_setup
  echo '{"a":1}' > "$SRC"
  install_managed_settings
  echo '{ broken' > "$SRC"
  run --separate-stderr install_managed_settings
  [ "$status" -eq 0 ]
  [ "$(cat "$DST")" = '{"a":1}' ]
  [[ "$stderr" == *"keeping the last good copy"* ]]
}

@test "a file that is JSON but not an object is treated as broken" {
  managed_setup
  echo '{"a":1}' > "$SRC"
  install_managed_settings
  echo '[1,2]' > "$SRC"
  install_managed_settings
  [ "$(cat "$DST")" = '{"a":1}' ]
}

@test "the last good copy is installed again after the install folder is lost" {
  managed_setup
  echo '{"a":1}' > "$SRC"
  install_managed_settings
  rm -rf "$HC_MANAGED_DIR"
  echo '{ broken' > "$SRC"
  install_managed_settings
  [ "$(cat "$DST")" = '{"a":1}' ]
}

@test "removing the file from the working folder removes the installed one" {
  managed_setup
  echo '{"a":1}' > "$SRC"
  install_managed_settings
  rm "$SRC"
  run --separate-stderr install_managed_settings
  [ ! -e "$DST" ]
  [ ! -e "$HC_STATUS/managed-settings.json" ]
}

@test "a link out of the working folder is refused like a broken file" {
  managed_setup
  echo '{"a":1}' > "$SRC"
  install_managed_settings
  rm "$SRC"
  echo '{"deploy_key":"secret"}' > "$BATS_TEST_TMPDIR/outside.json"
  ln -s "$BATS_TEST_TMPDIR/outside.json" "$SRC"
  run --separate-stderr install_managed_settings
  [ "$status" -eq 0 ]
  [ "$(cat "$DST")" = '{"a":1}' ]
  [[ "$stderr" == *"keeping the last good copy"* ]]
}

@test "a linked .agents folder is refused, and nothing is installed without a good copy" {
  managed_setup
  rmdir "$HC_WORKSPACE/.agents"
  mkdir "$BATS_TEST_TMPDIR/elsewhere"
  echo '{"deploy_key":"secret"}' > "$BATS_TEST_TMPDIR/elsewhere/managed-settings.json"
  ln -s "$BATS_TEST_TMPDIR/elsewhere" "$HC_WORKSPACE/.agents"
  run --separate-stderr install_managed_settings
  [ "$status" -eq 0 ]
  [ ! -e "$DST" ]
}

@test "two JSON values in one file are treated as broken" {
  managed_setup
  echo '{"a":1}' > "$SRC"
  install_managed_settings
  echo '[] {"b":2}' > "$SRC"
  install_managed_settings
  [ "$(cat "$DST")" = '{"a":1}' ]
}
