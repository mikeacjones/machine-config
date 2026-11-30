# ~/.bashrc — plain bash: PATH and aliases only, no plugins.
# zsh is the shell we use (~/.zshrc). Claude Code runs its commands in /bin/bash
# (CLAUDE_CODE_SHELL in ~/.claude/settings.json) and reads this file, so keep it quiet
# and working in macOS's bash 3.2. Keep the aliases in step with ~/.zshrc.

export PATH="$HOME/.local/bin:$HOME/.cargo/bin:$HOME/go/bin:/opt/homebrew/opt/mysql-client/bin:$PATH"

[ -s "$HOME/.config/envman/load.sh" ] && . "$HOME/.config/envman/load.sh"

# --- aliases ---
alias access-sa-demo="$HOME/.scripts/eks/access-sa-demo-eks-cluster.sh"
alias bluekctl="kubectl --context blue"
alias greenkctl="kubectl --context green"
alias bluek9s="k9s --context blue"
alias greenk9s="k9s --context green"
alias la="ls -la"
alias minikube-temp="$HOME/.scripts/minikube/temp-kube.sh"
