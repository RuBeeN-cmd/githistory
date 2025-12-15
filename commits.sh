#!/bin/bash

# Color codes
RED="\033[0;31m"
GREEN="\033[0;32m"
YELLOW="\033[0;33m"
BOLD_YELLOW="\033[1;33m"
CYAN="\033[0;36m"
RESET="\033[0m"

SCRIPT_DIR=$( cd -- "$( dirname -- "${BASH_SOURCE[0]}" )" &> /dev/null && pwd )

function check_time_range() {
	local start_time="$1"
	local end_time="$2"
	local commit_time="$3"

	if [[ "$commit_time" > "$start_time" && "$commit_time" < "$end_time" ]]; then
		return 0
	else
		return 1
	fi
}

function check_date_in_file() {
	local commit_date="$1"
	local json_calendar_file="$2"
	jq -e --arg date "$commit_date" 'index($date)' "$json_calendar_file" > /dev/null 2>&1
	if [ $? -eq 0 ]; then
		return 0
	else
		return 1
	fi
}

function get_commit_date_time() {
	git show -s --format="%ad" --date=format:"%d/%m/%Y %H:%M:%S" "$1"
}

function get_all_commits_since() {
	if [ "$#" -eq 0 ]; then
		git rev-list --reverse HEAD
	else
		git rev-list --reverse "$1"..HEAD
	fi
}

function print_commit_info() {
	for commit_id in $(get_all_commits_since "$@"); do
		msg="$(git log --format=%B -n 1 "$commit_id")"
		read commit_date commit_time <<< $(get_commit_date_time "$commit_id")
		local date_color=""
		local time_color=""
		check_time_range "08:00:00" "20:00:00" "$commit_time" && {
			time_color=${GREEN}
		} || {
			time_color=${RED}
		}
		check_date_in_file "$commit_date" "$SCRIPT_DIR/calendar_v2.json" && {
			date_color=${GREEN}
		} || {
			date_color=${RED}
		}
		printf "${commit_id:0:7} ${date_color}%s${RESET} ${time_color}%s${RESET}\n" "$commit_date" "$commit_time"
	done
}

function run() {
	local commit_choosed=$(print_commit_info "$@" | fzf --ansi \
		--preview 'git log --color=always -n 1 {1}' \
		--prompt 'Select Commit> ' \
		--header 'Select a commit to modify date/time' \
		--border | awk '{print $1}')
	echo -en "Change date\nChange time\nQuit\n" | fzf --prompt 'Select Action> ' \
		--header "$commit_choosed" \
		--preview "git log --color=always -n 1 ${commit_choosed}" \
		--border
}

if [ "$#" -lt 1 ] || [ "$#" -gt 2 ]; then
	echo "Usage: $0 [<path-to-repo>]"
	exit 1
fi

PATH=$PATH:$SCRIPT_DIR/bin
REPO_PATH="."

if [ "$#" -eq 1 ]; then
	REPO_PATH="$1"
fi

cd "$REPO_PATH" || { echo "Repository path not found: $REPO_PATH"; exit 1; }

run
