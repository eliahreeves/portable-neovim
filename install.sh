#!/usr/bin/env bash
set -euo pipefail

: "${XDG_CONFIG_HOME:=$HOME/.config}"

mkdir -p "$HOME/.local/share/nvim"
mkdir -p "$XDG_CONFIG_HOME/portable-neovim"

cat >"$XDG_CONFIG_HOME/portable-neovim/nvim" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail

mount_path="/project"
current_dir="$(pwd)"

# Find git project root; fall back to current directory
if project_root="$(git rev-parse --show-toplevel 2>/dev/null)"; then
	:
else
	project_root="$current_dir"
fi

# Compute relative dir (strip project_root prefix when appropriate)
case "$current_dir" in
	"$project_root" | "$project_root"/)
		relative_dir=""
		;;
	"$project_root"/*)
		relative_dir="${current_dir#"$project_root"}"
		;;
	*)
		# Not inside the git project root (we mounted project_root instead). Use basename.
		relative_dir="/$(basename "$current_dir")"
		;;
esac

# Build work_dir as mount_path + relative_dir (avoid duplicate slashes)
if [ -z "$relative_dir" ]; then
	work_dir="$mount_path"
else
	if [[ "$relative_dir" != /* ]]; then
		work_dir="$mount_path/$relative_dir"
	else
		work_dir="$mount_path$relative_dir"
	fi
fi

# Choose container runtime (podman preferred, fall back to docker)
if command -v podman >/dev/null 2>&1; then
	runtime=podman
elif command -v docker >/dev/null 2>&1; then
	runtime=docker
else
	echo "Error: neither 'podman' nor 'docker' is installed. Please install one to run the container." >&2
	exit 1
fi

image="docker.io/eliahreeves/portable-neovim"

# Prepare arguments: default to '.' when none provided
if [ $# -eq 0 ]; then
	args=(.)
else
	args=("$@")
fi

# Run the container with quoted expansions
"$runtime" run -it --rm \
	-v "${project_root}:${mount_path}" \
	-v "${HOME}/.local/share/nvim":/root/.local/share/nvim \
	-w "${work_dir}" \
	"${image}" "${args[@]}"

EOF

chmod +x "$XDG_CONFIG_HOME/portable-neovim/nvim"

# Add portable-neovim directory to the user's PATH in ~/.bashrc (idempotent)
bashrc="$HOME/.bashrc"
if ! grep -Fq "$XDG_CONFIG_HOME/portable-neovim" "$bashrc" 2>/dev/null; then
	cat >>"$bashrc" <<'BASHRC_SNIPPET'

# Added by portable-neovim installer: add portable neovim start script to PATH
if [ -d "${XDG_CONFIG_HOME:-$HOME/.config}/portable-neovim" ] && \
	 ! echo "${PATH:-}" | /bin/grep -Fq "${XDG_CONFIG_HOME:-$HOME/.config}/portable-neovim"; then
	export PATH="${XDG_CONFIG_HOME:-$HOME/.config}/portable-neovim:$PATH"
fi

BASHRC_SNIPPET
fi
