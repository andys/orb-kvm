#!/usr/bin/env bash
# orb_top.sh — list running KVM orbs, refreshing every 2 seconds (Ctrl-C to quit).
source "$(dirname "$(readlink -f "$0")")/lib.sh"

INTERVAL=${1:-2}
FMT='%-44s %8s %4s %5s %7s %9s %6s\n'

uptime_fmt() {
	local s=$1
	if ((s >= 86400)); then printf '%dd%02dh' $((s / 86400)) $((s % 86400 / 3600))
	elif ((s >= 3600)); then printf '%dh%02dm' $((s / 3600)) $((s % 3600 / 60))
	else printf '%dm%02ds' $((s / 60)) $((s % 60)); fi
}

snapshot() {
	local d n pid etimes rss pcpu count=0
	printf "$FMT" ORB PID CPU MEM RSS UPTIME %CPU
	for d in "$ORBS"/*/; do
		n=$(basename "$d")
		[[ -f $d/vm.env ]] || continue
		ORB_ID=$n
		orb_paths "$n"
		pid=$(orb_pid) || continue
		read -r etimes rss pcpu < <(ps -o etimes=,rss=,pcpu= -p "$pid") || continue
		load_vm_env
		printf "$FMT" "$n" "$pid" "$CPUS" "$MEM" \
			"$(numfmt --to=iec --from-unit=1024 "$rss")" "$(uptime_fmt "$etimes")" "$pcpu"
		count=$((count + 1))
	done
	printf '\n%d running — %s (every %ss, Ctrl-C to quit)\n' "$count" "$(date +%T)" "$INTERVAL"
}

trap 'tput cnorm; echo; exit 0' INT TERM
tput civis
while :; do
	out=$(snapshot)
	printf '\e[H\e[J%s\n' "$out"
	sleep "$INTERVAL"
done
