#!/bin/sh
# sh tests/feed.test.sh: runs feed.sh against a small fixture database with
# only the columns it reads, and checks the states that come from SQL:
# waiting (held work, a blocking wait, a PR watch), Done after a wait, and the
# cases that must not say Done (cancelled work, persistent tools).
set -eu
here=$(cd "$(dirname "$0")/.." && pwd)
home=$(mktemp -d)
trap 'rm -rf "$home"' EXIT
mkdir -p "$home/userdata"
echo "aaaaaaaa-0000-4000-8000-000000000001" > "$home/userdata/environment-id"

sqlite3 "$home/userdata/statev2.sqlite" <<'SQL'
CREATE TABLE orchestration_v2_projection_threads (thread_id TEXT, title TEXT, project_id TEXT, payload_json TEXT, deleted_at TEXT, archived_at TEXT, updated_at TEXT);
CREATE TABLE orchestration_v2_projection_runs (run_id TEXT, thread_id TEXT, ordinal INT, status TEXT, requested_at TEXT, completed_at TEXT, payload_json TEXT);
CREATE TABLE orchestration_v2_projection_turn_items (thread_id TEXT, run_id TEXT, node_id TEXT, ordinal INT, type TEXT, status TEXT, updated_at TEXT, payload_json TEXT);
CREATE TABLE orchestration_v2_projection_runtime_requests (thread_id TEXT, runtime_request_id TEXT, node_id TEXT, kind TEXT, status TEXT, created_at TEXT);
CREATE TABLE orchestration_v2_projection_nodes (node_id TEXT, payload_json TEXT);
CREATE TABLE orchestration_v2_projection_provider_threads (provider_thread_id TEXT, thread_id TEXT, payload_json TEXT, updated_at TEXT);
CREATE TABLE projection_projects (project_id TEXT, title TEXT, project_icon_json TEXT);

INSERT INTO orchestration_v2_projection_threads (thread_id, title, project_id, payload_json)
SELECT 'eeeeeeee-0000-4000-8000-00000000000' || k, k, 'p', CASE k
  WHEN '7' THEN '{"pullRequests":[{"number":7,"watch":{"checksPending":true},"source":"link"}]}'
  WHEN '8' THEN '{"pullRequests":[{"number":8,"watch":{"checksPending":false},"source":"link"}]}'
  WHEN '0' THEN json_object('settledAt', strftime('%Y-%m-%dT%H:%M:%fZ','now','-10 seconds'))
  ELSE '{}' END
FROM (SELECT '0' k UNION SELECT '1' UNION SELECT '2' UNION SELECT '3' UNION SELECT '4' UNION SELECT '5' UNION SELECT '6' UNION SELECT '7' UNION SELECT '8' UNION SELECT '9');

-- 1 waits on a running subagent; 2 its subagent finished 30 s ago (Done);
-- 3 its only wait was cancelled (no Done, not even the recent turn's);
-- 4 finished 30 s ago with no wait (Done); 5 a persistent tool ended (nothing);
-- 6 blocks on t3_thread_wait (waiting); 9 waits and runs other work (working);
-- 7 watches a PR with checks running (waiting); 8 its checks are done (nothing);
-- 0 finished 30 s ago and was settled since (nothing).
INSERT INTO orchestration_v2_projection_runs VALUES
  ('r0', 'eeeeeeee-0000-4000-8000-000000000000', 1, 'completed', strftime('%Y-%m-%dT%H:%M:%fZ','now','-90 seconds'), strftime('%Y-%m-%dT%H:%M:%fZ','now','-30 seconds'), '{}'),
  ('r1', 'eeeeeeee-0000-4000-8000-000000000001', 1, 'completed', strftime('%Y-%m-%dT%H:%M:%fZ','now','-90 seconds'), strftime('%Y-%m-%dT%H:%M:%fZ','now','-60 seconds'), '{}'),
  ('r2', 'eeeeeeee-0000-4000-8000-000000000002', 1, 'completed', strftime('%Y-%m-%dT%H:%M:%fZ','now','-400 seconds'), strftime('%Y-%m-%dT%H:%M:%fZ','now','-300 seconds'), '{}'),
  ('r3', 'eeeeeeee-0000-4000-8000-000000000003', 1, 'completed', strftime('%Y-%m-%dT%H:%M:%fZ','now','-90 seconds'), strftime('%Y-%m-%dT%H:%M:%fZ','now','-60 seconds'), '{}'),
  ('r4', 'eeeeeeee-0000-4000-8000-000000000004', 1, 'completed', strftime('%Y-%m-%dT%H:%M:%fZ','now','-90 seconds'), strftime('%Y-%m-%dT%H:%M:%fZ','now','-30 seconds'), '{}'),
  ('r5', 'eeeeeeee-0000-4000-8000-000000000005', 1, 'completed', strftime('%Y-%m-%dT%H:%M:%fZ','now','-400 seconds'), strftime('%Y-%m-%dT%H:%M:%fZ','now','-300 seconds'), '{}'),
  ('r6', 'eeeeeeee-0000-4000-8000-000000000006', 1, 'running', strftime('%Y-%m-%dT%H:%M:%fZ','now','-90 seconds'), NULL, '{}'),
  ('r9', 'eeeeeeee-0000-4000-8000-000000000009', 1, 'running', strftime('%Y-%m-%dT%H:%M:%fZ','now','-90 seconds'), NULL, '{}'),
  ('r7', 'eeeeeeee-0000-4000-8000-000000000007', 1, 'completed', strftime('%Y-%m-%dT%H:%M:%fZ','now','-400 seconds'), strftime('%Y-%m-%dT%H:%M:%fZ','now','-300 seconds'), '{}'),
  ('r8', 'eeeeeeee-0000-4000-8000-000000000008', 1, 'completed', strftime('%Y-%m-%dT%H:%M:%fZ','now','-400 seconds'), strftime('%Y-%m-%dT%H:%M:%fZ','now','-300 seconds'), '{}');
INSERT INTO orchestration_v2_projection_turn_items VALUES
  ('eeeeeeee-0000-4000-8000-000000000001', 'r1', 'n1', 1, 'subagent', 'running', strftime('%Y-%m-%dT%H:%M:%fZ','now','-50 seconds'), '{"title":"Review"}'),
  ('eeeeeeee-0000-4000-8000-000000000002', 'r2', 'n2', 1, 'subagent', 'completed', strftime('%Y-%m-%dT%H:%M:%fZ','now','-30 seconds'), '{"title":"Review"}'),
  ('eeeeeeee-0000-4000-8000-000000000003', 'r3', 'n3', 1, 'subagent', 'cancelled', strftime('%Y-%m-%dT%H:%M:%fZ','now','-10 seconds'), '{"title":"Review"}'),
  ('eeeeeeee-0000-4000-8000-000000000005', 'r5', 'n5', 1, 'dynamic_tool', 'completed', strftime('%Y-%m-%dT%H:%M:%fZ','now','-30 seconds'), '{"toolName":"monitor","input":{"persistent":true}}'),
  ('eeeeeeee-0000-4000-8000-000000000006', 'r6', 'n6', 1, 'dynamic_tool', 'running', strftime('%Y-%m-%dT%H:%M:%fZ','now','-50 seconds'), '{"toolName":"mcp__t3-code__t3_thread_wait","input":{}}'),
  ('eeeeeeee-0000-4000-8000-000000000009', 'r9', 'n9', 1, 'dynamic_tool', 'running', strftime('%Y-%m-%dT%H:%M:%fZ','now','-50 seconds'), '{"toolName":"mcp__t3-code__t3_thread_wait","input":{}}'),
  ('eeeeeeee-0000-4000-8000-000000000009', 'r9', 'n10', 2, 'dynamic_tool', 'running', strftime('%Y-%m-%dT%H:%M:%fZ','now','-40 seconds'), '{"toolName":"mcp__t3-code__delegate_task","input":{}}');
SQL

out=$(T3CODE_HOME="$home" sh "$here/feed.sh" once)
got=$(printf '%s' "$out" | jq -r '[.threads[] | "\(.id[-1:])=\(.state)"] | sort | join(" ")')
want="1=waiting 2=done 4=done 6=waiting 7=waiting 9=working"
[ "$got" = "$want" ] || { echo "feed test failed: got '$got', want '$want'" >&2; exit 1; }
# Done after a wait is timed by the wait's end, not the turn's.
ended=$(printf '%s' "$out" | jq -r '.threads[] | select(.id[-1:] == "2") | .ended')
[ "$ended" \> "$(sqlite3 :memory: "select strftime('%Y-%m-%dT%H:%M:%S', 'now', '-60 seconds')")" ] || { echo "feed test failed: done after a wait ended at $ended" >&2; exit 1; }

# What a working thread is doing: the newest step of this turn that has words.
# A: the newest step has no text yet, so the one before it speaks. B: only the
# turn before had words, so nothing. C: a thought that isn't "I'm ...ing", and a
# file read, which speaks only when nothing better does. D: a raw command never.
sqlite3 "$home/userdata/statev2.sqlite" <<'SQL'
DELETE FROM orchestration_v2_projection_runs; DELETE FROM orchestration_v2_projection_turn_items; DELETE FROM orchestration_v2_projection_threads;
INSERT INTO orchestration_v2_projection_threads (thread_id, title, project_id, payload_json)
  SELECT 'eeeeeeee-0000-4000-8000-00000000000' || k, k, 'p', '{}' FROM (SELECT 'a' k UNION SELECT 'b' UNION SELECT 'c' UNION SELECT 'd');
INSERT INTO orchestration_v2_projection_runs
  SELECT 'r' || k, 'eeeeeeee-0000-4000-8000-00000000000' || k, 2, 'running', '2026-01-01T00:00:00Z', NULL, '{}' FROM (SELECT 'a' k UNION SELECT 'b' UNION SELECT 'c' UNION SELECT 'd');
INSERT INTO orchestration_v2_projection_runs VALUES ('r0', 'eeeeeeee-0000-4000-8000-00000000000b', 1, 'completed', '2026-01-01T00:00:00Z', '2026-01-01T00:00:01Z', '{}'),
  ('rq', 'eeeeeeee-0000-4000-8000-00000000000a', 3, 'queued', '2026-01-01T00:00:00Z', NULL, '{}');
INSERT INTO orchestration_v2_projection_turn_items (thread_id, run_id, ordinal, type, status, payload_json) VALUES
  ('eeeeeeee-0000-4000-8000-00000000000a', 'ra', 1, 'reasoning', 'completed', '{"text":"I''m checking it"}'),
  ('eeeeeeee-0000-4000-8000-00000000000a', 'ra', 2, 'command_execution', 'completed', '{"input":"ls","description":"List files"}'),
  ('eeeeeeee-0000-4000-8000-00000000000a', 'ra', 3, 'command_execution', 'running', '{"input":""}'),
  ('eeeeeeee-0000-4000-8000-00000000000b', 'r0', 1, 'command_execution', 'completed', '{"input":"ls","description":"Old turn"}'),
  ('eeeeeeee-0000-4000-8000-00000000000b', 'rb', 2, 'assistant_message', 'completed', '{"text":"Will do."}'),
  ('eeeeeeee-0000-4000-8000-00000000000c', 'rc', 1, 'dynamic_tool', 'completed', '{"toolName":"Read","title":"Read /a/b.qml"}'),
  ('eeeeeeee-0000-4000-8000-00000000000c', 'rc', 2, 'reasoning', 'completed', '{"text":"The gate failed."}'),
  ('eeeeeeee-0000-4000-8000-00000000000d', 'rd', 1, 'command_execution', 'running', '{"input":"rm -rf x"}');
SQL
got=$(T3CODE_HOME="$home" sh "$here/feed.sh" once | jq -r '[.threads[] | "\(.id[-1:])=\([.steps[]?[3] | select(. != "")] | last // "-")"] | sort | join(" ")')
want="a=List files b=- c=Read /a/b.qml d=-"
[ "$got" = "$want" ] || { echo "feed test failed: doing got '$got', want '$want'" >&2; exit 1; }

# It looks again when something it shows changed, and only then.
T3CODE_HOME="$home" sh "$here/feed.sh" > "$home/out" & feed=$!
db="$home/userdata/statev2.sqlite"
sleep 4
sqlite3 "$db" "INSERT INTO orchestration_v2_projection_turn_items (thread_id, run_id, ordinal, type, status, updated_at, payload_json) VALUES ('eeeeeeee-0000-4000-8000-00000000000a', 'ra', 4, 'assistant_message', 'running', 'x', '{}')"
sleep 4
before=$(grep -c env "$home/out")
sqlite3 "$db" "INSERT INTO orchestration_v2_projection_turn_items (thread_id, run_id, ordinal, type, status, updated_at, payload_json) VALUES ('eeeeeeee-0000-4000-8000-00000000000a', 'ra', 5, 'command_execution', 'completed', 'y', '{\"description\":\"New step\"}')"
sleep 4
sqlite3 "$db" "UPDATE orchestration_v2_projection_threads SET archived_at = 'z' WHERE thread_id LIKE '%d'"
sleep 4
kill $feed; wait $feed 2>/dev/null || true
[ "$before" = 1 ] || { echo "feed test failed: printed $before times before the new step, want 1" >&2; exit 1; }
[ "$(grep env "$home/out" | tail -1 | grep -c 'New step')" = 1 ] || { echo "feed test failed: missed the new step" >&2; exit 1; }
[ "$(grep env "$home/out" | tail -1 | jq '.threads | length')" = 3 ] || { echo "feed test failed: missed that a thread was archived" >&2; exit 1; }
echo "feed tests passed"
