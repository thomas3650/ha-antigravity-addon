load helpers

# A fixed run's start, end and finding are its job's state; the run command
# sends a fixed name to the job runner. The agents are made up: alpha-run
# and beta-run. The runner itself is in runner.bats.

setup_file() {
  export TZ=Europe/Copenhagen
}

fixed_run_setup() {
  load_lib options env layout morning result run jobs fixed commands
  export HC_LIMIT_BIN="$BATS_TEST_DIRNAME/../ha-antigravity/rootfs/usr/local/bin/ha-antigravity-limit"
  ensure_layout
  mkdir -p "$HC_STATE" "$HC_WORKSPACE/jobs" "$HC_WORKSPACE/.agents/agents" "$HC_RESULTS" "$HC_JOBS"
  as_antigravity() { "$@"; }
  CHANGES="$BATS_TEST_TMPDIR/changes"; : > "$CHANGES"
  jobs_on_change() { echo "$1" >> "$CHANGES"; }
  CALLS="$BATS_TEST_TMPDIR/calls"; : > "$CALLS"
  raise_outcome() { echo "outcome $*" >> "$CALLS"; }
  clear_chat() { echo "clear" >> "$CALLS"; }
  local n
  for n in alpha-run beta-run; do
    jq -nc --arg n "$n" '{agent: $n, run_by: "automation", schedule: {time: "06:30"}, task: "Test.", enabled: true}' \
      > "$HC_WORKSPACE/jobs/$n.json"
    cp "$HC_WORKSPACE/jobs/$n.json" "$HC_JOBS/$n.json"
    touch "$HC_WORKSPACE/.agents/agents/$n.md"
  done
}

# state <name> <jq> - a field of the job's state.
state() {
  jq -r "$2" "$HC_JOB_STATE/$1.json"
}

# wait_runs - waits until every runner has ended, its last step included.
wait_runs() {
  local pidfile pid
  for pidfile in "$HC_JOB_STATE"/*.pid; do
    [[ -f "$pidfile" ]] || continue
    pid="$(cat "$pidfile")"
    while kill -0 "$pid" 2>/dev/null; do sleep 0.1; done
  done
  return 0
}

@test "a run of an agent with no fixed file changes no job state" {
  fixed_run_setup
  run_agent() { printf -v "$1" '%s' ok; }
  touch "$HC_WORKSPACE/.agents/agents/gamma-run.md"
  handle_command '"run gamma-run"'
  [ -z "$(ls "$HC_JOB_STATE" 2>/dev/null)" ]
  [ ! -s "$CHANGES" ]
  grep -qx 'outcome run ok gamma-run command' "$CALLS"
}

# running <name> - the state a running fixed job has, without a runner.
running() {
  _job_update "$1" '.status = "running" | .error = null | .last_run = $now' --argjson now "$(date +%s)"
}

@test "a fixed job whose state says running, without a runner, is not counted as a running job" {
  fixed_run_setup
  running alpha-run
  [ "$(state alpha-run .status)" = running ]
  [ -z "$(jobs_running)" ]
}

@test "after a restart a fixed job left running is failed" {
  fixed_run_setup
  running alpha-run
  [ "$(state alpha-run .status)" = running ]
  jobs_startup
  [ "$(state alpha-run .status)" = failed ]
  [ "$(state alpha-run .error)" = stopped ]
}

@test "publish_result keeps the body for root alone, with no Supervisor token" {
  fixed_run_setup
  unset SUPERVISOR_TOKEN
  MARKER="$HC_STATE/run-alpha-run.started"; : > "$MARKER"; touch -t 202001010000 "$MARKER"
  printf '%s' '{"count":1,"verdict":"v","text":"t"}' > "$HC_RESULTS/alpha-run.json"
  publish_result alpha-run "$MARKER"
  [ ! -e "$HC_STATE/result-alpha-run.body" ]
  [ "$(jq -r .verdict "$HC_STATE/fixed-alpha-run.body")" = v ]
  [ "$(jq -r .text "$HC_STATE/fixed-alpha-run.body")" = t ]
  case "$(uname)" in
    Darwin) [ "$(stat -f %Lp "$HC_STATE/fixed-alpha-run.body")" = 600 ] ;;
    *) [ "$(stat -c %a "$HC_STATE/fixed-alpha-run.body")" = 600 ] ;;
  esac
}

# real_claude - a stand-in for Antigravity CLI that writes the result file and
# keeps its environment, for the real run_agent.
real_claude() {
  STUB="$BATS_TEST_TMPDIR/stub"; mkdir -p "$STUB"
  cat > "$STUB/claude" <<EOT
#!/usr/bin/env bash
env > "$STUB/env"
printf '%s' '{"count":2,"verdict":"2 ting","text":"one\ntwo"}' > "$HC_RESULTS/alpha-run.json"
EOT
  chmod +x "$STUB/claude"
  export HC_AGY_BIN="$STUB/claude"
  unset SUPERVISOR_TOKEN
}

teardown() {
  declare -F jobs_stop >/dev/null && jobs_stop
  return 0
}

@test "the broker down does not stop a command's run or change its outcome, and the state is written" {
  fixed_run_setup; real_claude
  jobs_on_change() { return 1; }
  handle_command '"run alpha-run"'
  wait_runs
  grep -qx 'outcome run ok alpha-run command' "$CALLS"
  [ "$(state alpha-run .status)" = ok ]
  [ "$(state alpha-run .finding)" = "2 ting" ]
}

@test "a state that cannot be written does not stop a command's run" {
  fixed_run_setup; real_claude
  _job_update() { return 1; }
  handle_command '"run alpha-run"'
  wait_runs
  [ -f "$STUB/env" ]
  grep -qx 'outcome run ok alpha-run command' "$CALLS"
}

@test "a real run with fixed_log in the policy carries HA_AGY_JOB, and ends with the finding" {
  fixed_run_setup; real_claude
  printf '{"jobs":{"fixed_log":true}}' > "$HC_WORKSPACE/.agents/policy.json"
  handle_command '"run alpha-run"'
  wait_runs
  grep -qx 'HA_AGY_JOB=alpha-run' "$STUB/env"
  [ "$(state alpha-run .status)" = ok ]
  [ "$(state alpha-run .finding)" = "2 ting" ]
  [ "$(state alpha-run .text)" = $'one\ntwo' ]
}

@test "without fixed_log in the policy, or without a policy, the run has no HA_AGY_JOB" {
  fixed_run_setup; real_claude
  handle_command '"run alpha-run"'; wait_runs
  ! grep -q '^HA_AGY_JOB=' "$STUB/env"
  printf '{"jobs":{"fixed_log":false}}' > "$HC_WORKSPACE/.agents/policy.json"
  handle_command '"run alpha-run"'; wait_runs
  ! grep -q '^HA_AGY_JOB=' "$STUB/env"
  printf 'not json' > "$HC_WORKSPACE/.agents/policy.json"
  handle_command '"run alpha-run"'; wait_runs
  ! grep -q '^HA_AGY_JOB=' "$STUB/env"
  printf '{"jobs":{"fixed_log":true}}' > "$HC_WORKSPACE/.agents/policy.json"
  touch "$HC_WORKSPACE/.agents/agents/gamma-run.md"
  run fixed_marked gamma-run
  [ "$status" -eq 1 ]
}

@test "a standard-agent repo job runs as job-private, writes to results/jobs/<name>.json, and emits events under <name>" {
  fixed_run_setup
  touch "$HC_WORKSPACE/.agents/agents/job-private.md"
  rm "$HC_WORKSPACE/.agents/agents/alpha-run.md"
  jq -nc '{agent: "job-private", run_by: "jobs", schedule: {time: "23:45"}, task: "Follow the skill.", enabled: true}' \
    > "$HC_WORKSPACE/jobs/alpha-run.json"
  cp "$HC_WORKSPACE/jobs/alpha-run.json" "$HC_JOBS/alpha-run.json"
  STUB="$BATS_TEST_TMPDIR/stub-std"; mkdir -p "$STUB"
  cat > "$STUB/agy" <<EOT
#!/usr/bin/env bash
env > "$STUB/env"
cat > "$STUB/prompt"
printf '%s' '{"verdict":"Alt i orden","text":"Ingen fejl","notify":false}' > "$HC_JOB_RESULTS/alpha-run.json"
EOT
  chmod +x "$STUB/agy"
  export HC_AGY_BIN="$STUB/agy"
  unset SUPERVISOR_TOKEN
  # Stale result from a previous run must be cleared before starting.
  mkdir -p "$HC_JOB_RESULTS"
  printf '%s' '{"verdict":"stale","text":"old","notify":false}' > "$HC_JOB_RESULTS/alpha-run.json"
  handle_command '"run alpha-run"'
  wait_runs
  grep -qx 'HA_AGY_UNATTENDED=job-private' "$STUB/env"
  grep -qx 'HA_AGY_JOB=alpha-run' "$STUB/env"
  grep -qF "Your result file is $HC_JOB_RESULTS/alpha-run.json." "$STUB/prompt"
  grep -qF 'The task:' "$STUB/prompt"
  grep -qF 'Follow the skill.' "$STUB/prompt"
  grep -qx 'outcome run ok alpha-run command' "$CALLS"
  [ "$(state alpha-run .status)" = ok ]
  [ "$(state alpha-run .finding)" = "Alt i orden" ]
  [ "$(state alpha-run .text)" = "Ingen fejl" ]
}

@test "publish_result reads an explicit file path and keys body and event on the job name" {
  fixed_run_setup
  unset SUPERVISOR_TOKEN
  mkdir -p "$HC_JOB_RESULTS"
  MARKER="$HC_STATE/run-alpha-run.started"; : > "$MARKER"; touch -t 202001010000 "$MARKER"
  printf '%s' '{"verdict":"v2","text":"t2","notify":false}' > "$HC_JOB_RESULTS/alpha-run.json"
  publish_result alpha-run "$MARKER" "$HC_JOB_RESULTS/alpha-run.json"
  [ "$(jq -r .agent "$HC_STATE/fixed-alpha-run.body")" = alpha-run ]
  [ "$(jq -r .verdict "$HC_STATE/fixed-alpha-run.body")" = v2 ]
  [ "$(jq -r .count "$HC_STATE/fixed-alpha-run.body")" = 0 ]
}

@test "_job_forget removes a companion markdown report in results/jobs/<name>.md" {
  fixed_run_setup
  mkdir -p "$HC_JOB_RESULTS"
  printf '# Report\n' > "$HC_JOB_RESULTS/alpha-run.md"
  _job_forget alpha-run
  [ ! -e "$HC_JOB_RESULTS/alpha-run.md" ]
}

@test "a missed standard-agent repo job emits outcome under the job name, not job-private" {
  fixed_run_setup
  touch "$HC_WORKSPACE/.agents/agents/job-private.md"
  rm "$HC_WORKSPACE/.agents/agents/alpha-run.md"
  jq -nc '{agent: "job-private", run_by: "jobs", schedule: {time: "06:30"}, task: "Follow the skill.", timeout: 900, enabled: true}' \
    > "$HC_WORKSPACE/jobs/alpha-run.json"
  cp "$HC_WORKSPACE/jobs/alpha-run.json" "$HC_JOBS/alpha-run.json"
  # 07:05 is within [close, close + HC_JOB_TICK) after 06:30 + 900s + 900s = 07:00.
  now="$(_job_epoch "$(date +%F)" 07:05)"
  _jobs_tick_fixed alpha-run "$now" "$BATS_TEST_TMPDIR/copy.json"
  grep -qx 'outcome run missed alpha-run jobs' "$CALLS"
}
