# config.sh — settings for the KVM orb dispatcher. Sourced by lib.sh.
# Anything here can be overridden from the provider's environment.

# Where all state lives (layers, snapshots, orbs). Must be on a disk with room
# for qcow2 layers and memory dumps. Must be stable across reboots.
: "${ORBS_HOME:=$HOME/.local/share/kvm-orbs}"

# Defaults for orbs whose ORB_TYPE is unset or unknown.
: "${ORB_DEFAULT_CPUS:=4}"
: "${ORB_DEFAULT_MEM:=8G}"

# Size of the guest root filesystem. Sparse: costs only what is written.
: "${ORB_DISK_SIZE:=64G}"

# Orb types (names configured in Amp's provider "Orb types"). "cpus mem".
declare -gA ORB_TYPES=(
	[small]="2 4G"
	[medium]="4 8G"
	[large]="8 16G"
)

# Save guest RAM on pause so processes survive (like E2B / exe.dev).
# 0 = cold-boot on every spawn (disk only, like Docker).
: "${ORB_SAVE_MEMORY:=1}"

# Compress memory dumps with zstd when available (smaller, a bit slower).
: "${ORB_COMPRESS_MEMORY:=1}"

# Compress read-only qcow2 layers (base images and frozen deltas): zstd, zlib
# (slower to write, for a QEMU built without zstd) or none. The writable overlay
# is never compressed: qcow2 cannot rewrite compressed clusters in place.
: "${ORB_DISK_COMPRESSION:=zstd}"

# Allow Amp to resume RAM from an existing memory snapshot (e.g. `orbctl save
# --memory`). Off by default because this revives the source orb's processes,
# including its `amp orb bootstrap`. Amp only creates disk-only snapshots.
: "${ORB_SNAPSHOT_MEMORY:=0}"

# Flatten a disk chain into one layer (on top of the base image) once it gets
# deeper than this many layers, to keep IO fast.
: "${ORB_MAX_CHAIN:=8}"

# Mark guest RAM as mergeable for KSM (kernel samepage merging), so identical
# pages across orbs (same image, kernel, libraries) are stored once. The host
# must also run ksmd: see systemd/ksm.conf. 0 = opt out.
: "${ORB_KSM:=1}"

# Extra kernel command line for the guest.
: "${ORB_KERNEL_CMDLINE:=}"

# Seconds to wait for the guest agent after boot / resume.
: "${ORB_BOOT_TIMEOUT:=150}"
