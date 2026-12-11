#!/bin/bash

ALERT_IF_IN_NEXT_MINUTES=10
ALERT_POPUP_BEFORE_SECONDS=60
NERD_FONT_FREE="󱁕 "
NERD_FONT_MEETING="󰤙"
POPUP_STATE_FILE="${TMPDIR:-/tmp}/tmux-cal-popup.last"

# Read excluded calendars from env or ~/bin/.env (e.g. TMUX_CAL_EXCLUDE=training,you@example.com)
if [[ -z "${TMUX_CAL_EXCLUDE:-}" && -r "$HOME/bin/.env" ]]; then
	TMUX_CAL_EXCLUDE=$(awk -F= '/^[[:space:]]*(export[[:space:]]+)?TMUX_CAL_EXCLUDE=/{sub(/^[^=]*=/,""); gsub(/^["\x27]|["\x27]$/,""); print; exit}' "$HOME/bin/.env")
fi
EXCLUDE_CALS="${TMUX_CAL_EXCLUDE:-training}"

get_attendees() {
	attendees=$(
	icalBuddy \
		--includeEventProps "attendees" \
		--propertyOrder "datetime,title" \
		--noCalendarNames \
		--dateFormat "%A" \
		--includeOnlyEventsFromNowOn \
		--limitItems 1 \
		--excludeAllDayEvents \
		--separateByDate \
		--excludeEndDates \
		--bullet "" \
		--excludeCals "$EXCLUDE_CALS" \
		eventsToday)
}

parse_attendees() {
	attendees_array=()
	set -f
	for line in $attendees; do
		attendees_array+=("$line")
	done
	set +f
	number_of_attendees=$((${#attendees_array[@]}-3))
}

get_next_meeting() {
	next_meeting=$(icalBuddy \
		--includeEventProps "title,datetime" \
		--propertyOrder "datetime,title" \
		--noCalendarNames \
		--dateFormat "%A" \
		--includeOnlyEventsFromNowOn \
		--limitItems 1 \
		--excludeAllDayEvents \
		--separateByDate \
		--bullet "" \
		--excludeCals "$EXCLUDE_CALS" \
		eventsToday)
}

get_next_next_meeting() {
	end_timestamp=$(python3 - "$end_time" <<'PY'
from datetime import datetime
import sys

end_time = sys.argv[1]
now = datetime.now().astimezone()
dt = datetime.strptime(f"{now:%Y-%m-%d} {end_time}:01", "%Y-%m-%d %H:%M:%S").replace(tzinfo=now.tzinfo)
print(dt.strftime("%Y-%m-%d %H:%M:%S %z"))
PY
)
	tonight=$(python3 <<'PY'
from datetime import datetime
now = datetime.now().astimezone()
dt = now.replace(hour=23, minute=59, second=0, microsecond=0)
print(dt.strftime("%Y-%m-%d %H:%M:%S %z"))
PY
)
	next_next_meeting=$(
	icalBuddy \
		--includeEventProps "title,datetime" \
		--propertyOrder "datetime,title" \
		--noCalendarNames \
		--dateFormat "%A" \
		--limitItems 1 \
		--excludeAllDayEvents \
		--separateByDate \
		--bullet "" \
		--excludeCals "$EXCLUDE_CALS" \
		eventsFrom:"${end_timestamp}" to:"${tonight}")
}

parse_result() {
	array=()
	set -f
	for line in $1; do
		array+=("$line")
	done
	set +f
	time="${array[2]}"
	end_time="${array[4]}"
	title="${array[*]:5:30}"
}

to_epoch_today() {
	python3 - "$1" <<'PY'
from datetime import datetime
import sys

t = sys.argv[1]
now = datetime.now()
dt = datetime.strptime(f"{now:%Y-%m-%d} {t}", "%Y-%m-%d %H:%M:%S")
print(int(dt.timestamp()))
PY
}

calculate_times(){
	if [[ -z "$time" ]]; then
		epoc_meeting=""
		epoc_now=$(date +%s)
		epoc_diff=0
		minutes_till_meeting=99999
		return
	fi

	epoc_meeting=$(to_epoch_today "$time:00")
	epoc_now=$(date +%s)
	epoc_diff=$((epoc_meeting - epoc_now))
	minutes_till_meeting=$((epoc_diff/60))
}

display_popup() {
	local meeting_key
	meeting_key="$(date +%Y-%m-%d)|${time}|${title}"
	if [[ -r "$POPUP_STATE_FILE" ]] && [[ "$(cat "$POPUP_STATE_FILE")" == "$meeting_key" ]]; then
		return
	fi
	printf '%s\n' "$meeting_key" > "$POPUP_STATE_FILE"

	tmux display-popup \
		-S "fg=#eba0ac" \
		-w50% \
		-h50% \
		-d '#{pane_current_path}' \
		-T meeting \
		icalBuddy \
			--propertyOrder "datetime,title" \
			--noCalendarNames \
			--formatOutput \
			--includeEventProps "title,datetime,notes,url,attendees" \
			--limitItems 1 \
			--excludeAllDayEvents \
			--excludeCals "$EXCLUDE_CALS" \
			"${popup_query[@]}"
}

print_tmux_status() {
	if [[ $minutes_till_meeting -lt $ALERT_IF_IN_NEXT_MINUTES \
		&& $minutes_till_meeting -gt -60 ]]; then
		echo "$NERD_FONT_MEETING $time $title ($minutes_till_meeting minutes)"
	else
		echo "$NERD_FONT_FREE"
	fi

	if [[ $epoc_diff -gt 0 && $epoc_diff -le $ALERT_POPUP_BEFORE_SECONDS ]]; then
		display_popup
	fi
}

main() {
	popup_query=(--includeOnlyEventsFromNowOn eventsToday)
	get_attendees
	parse_attendees
	get_next_meeting
	parse_result "$next_meeting"
	calculate_times
	if [[ "$next_meeting" != "" && $number_of_attendees -lt 2 ]]; then
		get_next_next_meeting
		parse_result "$next_next_meeting"
		calculate_times
		popup_query=("eventsFrom:${end_timestamp}" "to:${tonight}")
	fi
	print_tmux_status
	# echo "$minutes_till_meeting | $number_of_attendees"
}

main
