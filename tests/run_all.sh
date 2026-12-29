#!/usr/bin/env bash
# Runs the checks that need Godot side by side, each with its own user:// folder (saves,
# settings.cfg) so they do not see each other's files, then prints each log in turn with
# its time and fails if any of them failed. frame_test measures frame times, so it runs by
# itself after the others, and then once more without worker threads, as in the browser
# (frame_browser). Where only times were over, a frame test is played once more, and fails on what was over both times: a
# shared machine's slow spell falls on another scenario each time, a frame grown dearer stays so. A spell of minutes covers
# both, so CI has another machine judge what was over twice: SLOW_LATER=file has such times written there and the check
# passed, SLOW_BEFORE=<those lines> fails only on what is over here too. server_test listens on a port of its own (7791). The unit tests write mods
# of their own into content/, so they play in copies of the tree. Run from the
# repo root after --import:
#     tests/run_all.sh                       all of them
#     tests/run_all.sh run_tests save_test   only these, side by side
# The checks: parse (every script compiles), validate (the mods' data), report (the content
# reports in docs/generated are fresh), balance (the balance tables in docs/balance are fresh), run_tests (the unit
# tests: run_tests_world and run_tests_game side by side, the two parts of run_tests.gd, see its --part), save_test
# (save_test_story and save_test_windows side by side, the two parts of save_test.gd, see its --part), progress_hunting,
# progress_metal and progress_other (the three parts of progress_test, see its --part),
# progress_test (the whole way in one run), server_test, frame_test, frame_browser, and shaders_android and shaders_gl
# (every shader drawn once, tools/shader_check.gd: on Android's renderer and on the browser's and the PC's). The last two
# need a screen and Mesa's software drivers: apt-get install xvfb mesa-vulkan-drivers libgl1-mesa-dri, and spirv-tools
# for the shaders' programs on Android's renderer to be looked over by Vulkan's rules.
# By name only, played every night (nightly.yml): hands_world and hands_menu, hands at random on the game's screen for five
# minutes, in a world and from the main menu on (tests/hands_test.gd; TEST_SEED=<n> for other hands).
# A check that passes but takes more than 3/4 of its time limit is warned of (in GitHub
# Actions as a warning on the run): split it or raise the limit before it times out.
# GODOT=path/to/godot if it is not on PATH; LOGS=dir keeps each check's log there (CI
# uploads them); in GitHub Actions the times and results also go to the job's summary.
# Quiet by default outside GitHub Actions: one line per check (time, exit code, counts), the
# FAIL / SCRIPT ERROR lines of a check that did not pass, and the full logs in LOGS (default
# logs/, which git ignores). VERBOSE=1, or GITHUB_ACTIONS, prints every full log as before,
# and after them the failing checks' FAIL / SCRIPT ERROR lines again (`What failed:`).
set -u
verbose=
if [ -n "${VERBOSE:-}" ] || [ -n "${GITHUB_ACTIONS:-}" ]; then verbose=1; fi
if [ -z "$verbose" ]; then LOGS=${LOGS:-logs}; fi
godot=${GODOT:-godot}
case $godot in /*) ;; */*) godot=$PWD/$godot ;; esac
out=$(mktemp -d)
trap 'rm -rf "$out"' EXIT
declare -A script=(
	[parse]=tools/parse_check.gd [validate]=tools/validate.gd [report]=tools/content_report.gd [balance]=tools/balance_report.gd
	[run_tests_world]=tests/run_tests.gd [run_tests_game]=tests/run_tests.gd
	[save_test_story]=tests/save_test.gd [save_test_windows]=tests/save_test.gd [progress_test]=tests/progress_test.gd
	[progress_hunting]=tests/progress_test.gd [progress_metal]=tests/progress_test.gd [progress_other]=tests/progress_test.gd
	[frame_test]=tests/frame_test.gd [frame_browser]=tests/frame_test.gd [server_test]=tests/server_test.gd
	[hands_world]=tests/hands_test.gd [hands_menu]=tests/hands_test.gd
	[shaders_android]=tools/shader_check.gd [shaders_gl]=tools/shader_check.gd)
declare -A args=([report]=--check [balance]=--check [progress_hunting]="--part hunting" [progress_metal]="--part metal"
	[hands_world]="--part world" [hands_menu]="--part menu"
	[progress_other]="--part other" [frame_browser]=--no-threads [shaders_android]=mobile [shaders_gl]=gl_compatibility
	[run_tests_world]="--part world" [run_tests_game]="--part game"
	[save_test_story]="--part story" [save_test_windows]="--part windows")
# The renderer of a check that draws; the others run with --headless.
declare -A drawn=([shaders_android]="--rendering-method mobile --rendering-driver vulkan"
	[shaders_gl]="--rendering-method gl_compatibility --rendering-driver opengl3")
declare -A limit=([parse]=120 [validate]=120 [report]=120 [balance]=120 [run_tests_world]=750 [run_tests_game]=750
	[save_test_story]=300 [save_test_windows]=300 [progress_test]=2400
	[progress_hunting]=1500 [progress_metal]=1500 [progress_other]=1500 [frame_test]=600 [frame_browser]=600 [server_test]=450
	[hands_world]=600 [hands_menu]=600
	[shaders_android]=300 [shaders_gl]=300)
# Mesa's Vulkan that draws on the processor (a cloud session has it in /opt/lavapipe), and its shader optimiser off:
# what is drawn is looked at by nobody, and to build it takes half the time.
if [ -z "${VK_ICD_FILENAMES:-}" ]; then
	for f in /usr/share/vulkan/icd.d/lvp_icd*.json /opt/lavapipe/lvp_icd.json; do
		[ -f "$f" ] && export VK_ICD_FILENAMES="$f" && break
	done
fi
export GALLIVM_PERF="${GALLIVM_PERF:-nopt}"
# A name that stands for several checks.
declare -A parts=([run_tests]="run_tests_world run_tests_game" [save_test]="save_test_story save_test_windows")
# The checks that play in a copy of the tree. The unit tests' own mods (content/_*) are for them alone: another
# part of them would remove them, server_test would count them among the server's files.
declare -A copied=([run_tests_world]=1 [run_tests_game]=1)
failed=()
summary=()

# The tree as it is now, with its import, copied into the new folder $1 (some 150 MB, a second or two).
copy_tree() {
	mkdir "$1" && tar -cf - --exclude=./.git --exclude=./logs --exclude=./build --exclude='./content/_*' . | tar -xf - -C "$1"
}

# The names of the times that were over in the log $1 (frame_test.gd, _check_time), sorted.
slow_keys() {
	grep -oE '^FAIL: \[time: [^]]+\]' "$1" | sort -u
}

# Whether the test of the log $1 played to its end and nothing but times failed in it.
only_times() {
	grep -qE '^FAIL: \[time: ' "$1" && ! grep -E '^FAIL|SCRIPT ERROR' "$1" | grep -qvE '^FAIL: \[time: ' \
		&& grep -qE '^[0-9]+ checks, [0-9]+ failed' "$1"
}

# Runs the named checks at once and prints their logs.
batch() {
	local names=()
	for n in "$@"; do
		# shellcheck disable=SC2206 # the parts are words
		names+=(${parts[$n]:-$n})
	done
	set -- "${names[@]}"
	for n in "$@"; do
		[ -n "${script[$n]:-}" ] || { echo "unknown check $n (one of: ${!parts[*]} ${!script[*]})"; exit 2; }
		mkdir -p "$out/$n.data"
		(
			if [ -n "${copied[$n]:-}" ]; then
				if ! { copy_tree "$out/$n.tree" && cd "$out/$n.tree"; } >"$out/$n.log" 2>&1; then
					echo "FAIL: the tree could not be copied into $out" >>"$out/$n.log"
					echo "1 0" >"$out/$n.code"
					exit
				fi
			fi
			start=$SECONDS
			screen=()
			[ -n "${drawn[$n]:-}" ] && screen=(xvfb-run -a -s "-screen 0 640x360x24")
			if [ "$n" = shaders_android ]; then
				if command -v spirv-val >/dev/null || [ -n "${GITHUB_ACTIONS:-}" ]; then
					# Mesa writes each program it is given there (none it has kept from another run).
					mkdir "$out/programs"
					export MESA_SPIRV_DUMP_PATH="$out/programs" MESA_SHADER_CACHE_DISABLE=true
				else
					echo "shaders_android: no spirv-val (apt-get install spirv-tools): the programs are not looked over"
				fi
				# The engine with the shaders the APK gets (tools/android_patch.py): what is built here is what the phone builds.
				python3 tools/android_patch.py "$(command -v "$godot")" "$out/godot" >"$out/$n.log" 2>&1 && godot=$out/godot \
					|| { echo "1 $((SECONDS - start))" >"$out/$n.code"; exit; }
			fi
			# shellcheck disable=SC2086,SC2329 # the arguments are words
			play() {
				XDG_DATA_HOME="$out/$n.data" "${screen[@]}" timeout "${limit[$n]}" "$godot" ${drawn[$n]:---headless} --path . \
					--script "res://${script[$n]}" ${args[$n]:+-- ${args[$n]}}
			}
			play >"$out/$n.log" 2>&1
			code=$?
			if [ "$code" != 0 ] && only_times "$out/$n.log"; then
				rm -rf "$out/$n.data" && mkdir "$out/$n.data"
				play >"$out/$n.again" 2>&1
				code=$?
				if [ "$code" != 0 ] && only_times "$out/$n.again"; then
					# What was over both times here, and on the machine before this one where there was one.
					comm -12 <(slow_keys "$out/$n.log") <(slow_keys "$out/$n.again") >"$out/$n.slow"
					if [ -n "${SLOW_BEFORE:-}" ]; then
						comm -12 "$out/$n.slow" <(sed -n "s/^$n: //p" <<<"$SLOW_BEFORE" | sort -u) >"$out/$n.still"
						mv "$out/$n.still" "$out/$n.slow"
					fi
					if [ ! -s "$out/$n.slow" ]; then
						code=0
					elif [ -n "${SLOW_LATER:-}" ]; then
						sed "s/^/$n: /" "$out/$n.slow" >>"$SLOW_LATER"
						code=0
					fi
				fi
				{
					echo "=== $n once more: only times were over the first time"
					cat "$out/$n.again"
				} >>"$out/$n.log"
			fi
			echo "$code $((SECONDS - start))" >"$out/$n.code"
			rm -rf "$out/$n.tree"
		) &
	done
	wait
	for n in "$@"; do
		read -r code secs <"$out/$n.code"
		if [ -n "${GITHUB_ACTIONS:-}" ]; then echo "::group::$n: $secs s, exit $code"; else echo "=== $n: $secs s, exit $code"; fi
		[ -n "$verbose" ] && cat "$out/$n.log"
		[ -n "${GITHUB_ACTIONS:-}" ] && echo "::endgroup::"
		local result=passed note=
		if [ "$code" = 0 ] && [ -f "$out/$n.again" ]; then
			# Said aloud: one seen here often has grown dearer, whatever the machine.
			if [ -n "${SLOW_LATER:-}" ] && [ -s "$out/$n.slow" ]; then
				note=", over in both passes, another machine judges: $(paste -sd ';' "$out/$n.slow")"
				[ -n "${GITHUB_ACTIONS:-}" ] && echo "::warning title=$n was over its times twice, another machine judges::${note#, }"
			else
				note=", over once: $(slow_keys "$out/$n.log" | paste -sd ';')"
				[ -n "${GITHUB_ACTIONS:-}" ] && echo "::warning title=$n was over its times and then was not::${note#, }"
			fi
		fi
		if [ "$code" = 124 ]; then
			echo "$n: timed out after ${limit[$n]} s"
			result="timed out after ${limit[$n]} s"
			failed+=("$n")
		elif [ "$code" != 0 ]; then
			result="failed (exit $code)"
			failed+=("$n")
		elif grep -q 'SCRIPT ERROR' "$out/$n.log"; then
			# A runtime error aborts the function it is in, and the test goes on without
			# the checks after it: the exit code alone does not show it.
			echo "$n: script errors in the log:"
			grep -A2 'SCRIPT ERROR' "$out/$n.log" | head -20
			result="script errors"
			failed+=("$n")
		elif [ $((secs * 4)) -gt $((limit[$n] * 3)) ]; then
			# Passed, but close to the limit: a slower machine or the next change times it out.
			echo "$n: took $secs s, over 3/4 of its limit of ${limit[$n]} s"
			[ -n "${GITHUB_ACTIONS:-}" ] && echo "::warning title=$n is close to its time limit::$secs s of ${limit[$n]} s: split it or raise the limit"
			note+=", over 3/4 of the limit (${limit[$n]} s)"
		fi
		# The line of counts each check ends with ("3211 checks, 0 failed", "content OK: …").
		local counts
		counts=$(grep -E '[0-9]+ checks, [0-9]+ fail|^content OK|content problems|(scripts|shaders), [0-9]+ do not|^content reports|stale|^fresh' "$out/$n.log" | tail -1)
		summary+=("| $n | $secs | $result$note | ${counts//|/\\|} |")
		[ -z "$verbose" ] && [ -n "$counts" ] && echo "    $counts"
		if [ "$result" != passed ]; then
			[ -n "${GITHUB_ACTIONS:-}" ] && echo "::error title=$n $result::$(grep -m1 -E '^FAIL|^content:|ERROR' "$out/$n.log" | head -c 300)"
			{
				echo "$n: $result"
				grep -E '^FAIL' "$out/$n.log" | head -10
				grep -A2 'SCRIPT ERROR' "$out/$n.log" | head -12
				[ "$code" = 124 ] && tail -5 "$out/$n.log"
			} | sed 's/^/    /' >>"$out/fails.txt"
			if [ -z "$verbose" ]; then
				grep -E -A2 '^FAIL|SCRIPT ERROR|^content:|^ERROR' "$out/$n.log" | head -30
				echo "    full log: ${LOGS}/$n.log"
			fi
		fi
		if [ -n "${LOGS:-}" ]; then
			mkdir -p "$LOGS" && cp "$out/$n.log" "$LOGS/$n.log"
		fi
	done
}

if [ $# -gt 0 ]; then
	batch "$@"
else
	batch parse validate report balance run_tests save_test progress_hunting progress_metal progress_other server_test \
		shaders_android shaders_gl
	batch frame_test
	batch frame_browser
fi
if [ -n "${GITHUB_STEP_SUMMARY:-}" ]; then
	{
		echo "| check | s | result | counts |"
		echo "|---|---|---|---|"
		printf '%s\n' "${summary[@]}"
		if [ -s "$out/fails.txt" ]; then
			echo
			echo '```'
			cat "$out/fails.txt"
			echo '```'
		fi
	} >>"$GITHUB_STEP_SUMMARY"
fi
if [ ${#failed[@]} -gt 0 ]; then
	# Again at the very end: printed whole, the logs after a failing check's (server_test's is
	# ~13k lines) push its FAIL lines out of the last 5000 lines a job's log is read by.
	if [ -n "$verbose" ] && [ -s "$out/fails.txt" ]; then
		echo "What failed:"
		cat "$out/fails.txt"
	fi
	echo "Failed: ${failed[*]}"
	[ -n "${GITHUB_ACTIONS:-}" ] && echo "::error::Failed: ${failed[*]}"
	exit 1
fi
echo "All passed"
