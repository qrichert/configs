if status is-interactive
    # Commands to run in interactive sessions can go here.

    # Remove login message.
    set -U fish_greeting

    # Vim mode.
    set -g fish_key_bindings fish_vi_key_bindings
    set fish_cursor_default block
    set fish_cursor_insert line
    set fish_cursor_replace_one underscore
    set fish_cursor_replace underscore
    set fish_cursor_external line
    set fish_cursor_visual block
    bind -M insert \cf forward-char # Re-enable <C-f> in Vim mode.
end

if command -v eza > /dev/null
    function ls --wraps=eza
        set -l eza_args
        for arg in $argv
            if test "$arg" = "-rtl"
                set --append eza_args -l --sort=modified
            else
                set --append eza_args "$arg"
            end
        end
        command eza $eza_args
    end
end

if command -v bat > /dev/null
    alias cat="bat"
end

alias vim="nvim"
alias j="just"
alias git="LANG=en_US.UTF-8 $(which git)"
alias gti="git"
alias k="kubectl"
alias watch="watch --color"
alias pra="prek run --all-files"
alias pr=":"
alias prettier="npx prettier@latest --write --prose-wrap=always --print-width=72"
alias claude="claude --allow-dangerously-skip-permissions"
# https://github.com/openai/codex/issues/14601#issuecomment-5719648876
alias codex="codex --profile=local"

export EDITOR=nvim
export LESSCHARSET="UTF-8"
export LESS="-R -F -X"
export PRE_COMMIT_ALLOW_NO_CONFIG=1
export CRONRUNNER_ENV="$HOME/.cron.env"

# bun
set --export BUN_INSTALL "$HOME/.bun"
set --export PATH $BUN_INSTALL/bin $PATH

function localip
    switch (uname)
        case Darwin # macOS
            ipconfig getifaddr (route get default | awk '/interface: /{print $2}')
        case Linux # Linux
            ip route get 1 | awk '{print $7}'
        case '*'
            echo "Unsupported OS"
    end
end

function history
    builtin history --show-time='%h/%d - %H:%M:%S '
end

fish_add_path "$HOME/.local/bin"

if test -f "$HOME/.local.fish"
    source "$HOME/.local.fish"
end
