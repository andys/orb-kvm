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

iec() { numfmt --to=iec --from-unit=1024 "$1"; }

# Host memory from /proc/meminfo (values in KiB). Used = Total - Free - Buffers - Cache,
# matching free(1); Cache = Cached + SReclaimable.
host_mem() {
	local total free buffers cached srecl avail used cache
	while read -r k v _; do
		case $k in
			MemTotal:) total=$v ;; MemFree:) free=$v ;; Buffers:) buffers=$v ;;
			Cached:) cached=$v ;; SReclaimable:) srecl=$v ;; MemAvailable:) avail=$v ;;
		esac
	done </proc/meminfo
	cache=$((cached + srecl))
	used=$((total - free - buffers - cache))
	printf 'HOST  Total %s  Used %s  Free %s  Cache %s  Avail %s\n' \
		"$(iec "$total")" "$(iec "$used")" "$(iec "$free")" "$(iec $((cache + buffers)))" "$(iec "$avail")"
}

# KSM: pages_sharing = extra mappings deduplicated onto pages_shared, i.e. pages saved.
host_ksm() {
	local k=/sys/kernel/mm/ksm run shared sharing pg_kb
	[[ -r $k/run ]] || { echo 'KSM   not available'; return; }
	run=$(<"$k/run") shared=$(<"$k/pages_shared") sharing=$(<"$k/pages_sharing")
	pg_kb=$(($(getconf PAGESIZE) / 1024))
	if ((run != 1)) && ((sharing == 0)); then echo 'KSM   off'; return; fi
	printf 'KSM   Saved %s  Shared %s  (%s)\n' \
		"$(iec $((sharing * pg_kb)))" "$(iec $((shared * pg_kb)))" \
		"$( ((run == 1)) && echo running || echo stopped)"
}

snapshot() {
	local d n pid etimes rss pcpu count=0
	host_mem
	host_ksm
	echo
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
			"$(iec "$rss")" "$(uptime_fmt "$etimes")" "$pcpu"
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
