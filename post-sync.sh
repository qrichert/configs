#!/usr/bin/env bash

# Source machine-specific values (home, work, server, etc.).
[[ -f ~/.deezenv ]] && . ~/.deezenv

# Create local Git config if missing.
if [[ ! -e $HOME/.gitconfig.local ]]; then
    [[ -n $DEEZ_VERBOSE ]] && echo "Create local Git config."
    git config --file "$HOME/.gitconfig.local" user.email "${EMAIL:-quentin@richert.co}"
fi

# Create local fish config if missing.
if [[ ! -e $HOME/.local.fish ]]; then
    [[ -n $DEEZ_VERBOSE ]] && echo "Create local fish config."
    touch "$HOME/.local.fish"
fi

# Trim Neovim config on low-powered machines, or when forced via
# `DEEZ_NVIM_MINIMAL` (e.g. servers, where plugins are an unwanted
# attack surface).
nb_cpu_cores=$(getconf _NPROCESSORS_ONLN 2>/dev/null || echo 0)
if (( $nb_cpu_cores < 2 )) || [[ -n $DEEZ_NVIM_MINIMAL ]]; then
    [[ -n $DEEZ_VERBOSE ]] && echo "Trimming Neovim \`init.lua\` to minimal config."
    sed '/-- END OF MINIMAL CONFIG --/q' ~/.config/nvim/init.lua > /tmp/init.lua
    mv /tmp/init.lua ~/.config/nvim/init.lua
fi

# Alias SSH terminfo for Ghostty.
mkdir -p -m 700 ~/.ssh
if ! grep -qF "SetEnv TERM=xterm-256color" ~/.ssh/config; then
    [[ -n $DEEZ_VERBOSE ]] && echo "Alias SSH terminfo for Ghostty."
    echo "" >> ~/.ssh/config
    cat ./.config/ghostty/ssh.txt >> ~/.ssh/config
fi

# Share agent skills with Claude.
mkdir -p ~/.claude/skills
for skill_directory in ./.agents/skills/*; do
    [[ -d $skill_directory ]] || continue
    skill_directory=~/.agents/skills/${skill_directory##*/}

    skill_link=~/.claude/skills/${skill_directory##*/}
    [[ -e $skill_link && ! -L $skill_link ]] && continue

    [[ -n $DEEZ_VERBOSE ]] && echo "Share agent skill with Claude: ${skill_directory##*/}."
    ln -sfn "$skill_directory" "$skill_link"
done

# Build Codex's global instructions. Codex reads a single global file
# and doesn't expand imports (unlike Claude's `@path`), so join the
# shared instructions and the Codex-only ones. It loads the override
# instead of `AGENTS.md`, which can then hold only the Codex-only ones.
[[ -n $DEEZ_VERBOSE ]] && echo "Build Codex instructions."
{
    cat ~/.agents/AGENTS.md
    echo
    cat ~/.codex/AGENTS.md
} > ~/.codex/AGENTS.override.md
