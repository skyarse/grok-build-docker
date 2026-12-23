export GROK_HOME=/core
export GROK_BIN_DIR=/core/bin
export MISE_DATA_DIR=/utilities/mise
export MISE_CONFIG_DIR=/utilities/mise/config
export MISE_CACHE_DIR=/utilities/mise/cache
export CARGO_HOME=/utilities/cargo
export RUSTUP_HOME=/utilities/rustup
export UV_CACHE_DIR=/utilities/uv/cache
export UV_PYTHON_INSTALL_DIR=/utilities/uv/python
export UV_TOOL_DIR=/utilities/uv/tools
export NPM_CONFIG_PREFIX=/utilities/npm
export GH_CONFIG_DIR=/core/gh
export GIT_CONFIG_GLOBAL=/core/gitconfig
export PATH="/usr/local/libexec/ghwrap:/core/bin:/utilities/mise/shims:/utilities/cargo/bin:/utilities/uv/tools/bin:/utilities/npm/bin:/usr/local/sbin:/usr/sbin:/usr/local/bin:/usr/bin:/sbin:/bin"
eval "$(mise activate zsh)"
eval "$(starship init zsh)"
if ! command -v grok >/dev/null 2>&1; then
  echo "grok is not on PATH. Last lines of /core/grok-install.log:"
  tail -n 40 /core/grok-install.log 2>/dev/null || true
else
  echo "Ready. Sign in once with 'grok login --device-auth', then run 'grok'. Install tools with 'mise use -g <tool>@latest'."
fi
