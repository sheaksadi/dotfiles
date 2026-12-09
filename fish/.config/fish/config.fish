# ~/.config/fish/config.fish - translated from dotfiles/zsh/.zshrc
# Built into fish, so not needed here: autosuggestions, syntax highlighting,
# case-insensitive menu completion, autocd, shared history without duplicates.

# ===== PATH =====
# fish_add_path skips directories that do not exist and never adds a path twice.
fish_add_path -g $HOME/.cargo/bin
fish_add_path -g $HOME/.local/bin
fish_add_path -g /opt/nvim-linux-x86_64/bin
fish_add_path -g /usr/local/go/bin
fish_add_path -g /usr/local/bin
fish_add_path -g -a $HOME/go/bin
command -q go; and fish_add_path -g -a (go env GOPATH)/bin
fish_add_path -g -a /snap/bin /opt/nvim
fish_add_path -g -a $HOME/.lmstudio/bin

set -gx ANDROID_HOME $HOME/Android/Sdk
set -gx NDK_HOME $ANDROID_HOME/ndk/29.0.13846066
fish_add_path -g -a $ANDROID_HOME/platform-tools $ANDROID_HOME/cmdline-tools/latest/bin

set -gx BUN_INSTALL $HOME/.bun
fish_add_path -g $BUN_INSTALL/bin

set -gx PNPM_HOME $HOME/.local/share/pnpm
fish_add_path -g $PNPM_HOME/bin

fish_add_path -g $HOME/.opencode/bin

# ===== fzf =====
set -l fd_cmd fd
if command -q fdfind
    set fd_cmd fdfind
    alias fd=fdfind
end
set -gx FZF_DEFAULT_COMMAND "$fd_cmd --type f --hidden --no-ignore --exclude node_modules --exclude dist --exclude .next --exclude .nuxt --exclude .cache"
set -gx FZF_CTRL_T_COMMAND $FZF_DEFAULT_COMMAND

# Preview with bat (batcat on Debian), else plain cat.
set -l previewer cat
command -q bat; and set previewer "bat --color=always"
command -q batcat; and set previewer "batcat --color=always"
set -gx FZF_DEFAULT_OPTS "--height 40% --layout=reverse --border --preview '$previewer {}'"
command -q batcat; and alias bat=batcat

# Fuzzy find and open in nvim
function nzf
    set -l selected (fzf); or return
    nvim $selected
end

# ===== Aliases =====
alias ll='ls -lah --color=auto'
alias la='ls -a --color=auto'
alias l='ls -cf'
alias ls='ls --color=auto'
alias ..='cd ..'
alias ...='cd ../..'
alias cdw='cd /mnt/c/Users/sheaksadi/'

alias nv=nvim
alias vim=nvim

alias grep='grep --color=auto'
alias df='df -h'
alias du='du -h'

# git: abbreviations expand when typed, so history shows the full command
abbr -a gs git status
abbr -a ga git add
abbr -a gc git commit
abbr -a gcm git commit -m
abbr -a gp git push

if status is-interactive
    set -g fish_greeting

    # ===== vi mode =====
    fish_vi_key_bindings
    set -g fish_cursor_default block      # normal mode: steady block
    set -g fish_cursor_insert line        # insert mode: steady line
    set -g fish_cursor_replace_one underscore
    set -g fish_cursor_visual block
    set -g fish_escape_delay_ms 10

    # Ctrl+P / Ctrl+N: history search by what is typed (zsh history-search-*)
    bind -M insert \cp history-prefix-search-backward
    bind -M insert \cn history-prefix-search-forward
    bind \cp history-prefix-search-backward
    bind \cn history-prefix-search-forward

    # Ctrl+Y: accept the autosuggestion
    bind -M insert \cy accept-autosuggestion
    bind \cy accept-autosuggestion

    # Alt+Left / Alt+Right: back and forward in directory history, even with text typed
    for mode in default insert
        bind -M $mode alt-left 'prevd >/dev/null; commandline -f repaint'
        bind -M $mode alt-right 'nextd >/dev/null; commandline -f repaint'
    end

    # Ctrl+F: tmux sessionizer
    bind -M insert \cf '~/.config/tmux/tmux-sessionizer.sh; commandline -f repaint'
    bind \cf '~/.config/tmux/tmux-sessionizer.sh; commandline -f repaint'

    # fzf key bindings (Ctrl+T, Ctrl+R, Alt+C)
    command -q fzf; and fzf --fish | source

    # zoxide as cd
    command -q zoxide; and zoxide init --cmd cd fish | source

    # Prompt
    if command -q oh-my-posh
        oh-my-posh init fish --config ~/.config/oh-my-posh/themes/M365Princess.omp.json | source

        # vi mode as a pill before the prompt's ❯, in the theme's colours,
        # instead of fish's default [N]/[I] in front of the prompt.
        # oh-my-posh's prompt is cached; only the pill redraws on a mode change.
        function fish_mode_prompt
        end
        # repaint-mode only redraws fish_mode_prompt, so redraw the whole prompt
        function __vi_pill_repaint --on-variable fish_bind_mode
            commandline -f repaint
        end
        functions -e _omp_fish_prompt # left over when the config is sourced again
        functions -c fish_prompt _omp_fish_prompt
        function fish_prompt
            set -l letter I
            set -l bg 047E84 # teal
            switch $fish_bind_mode
                case default
                    set letter N
                    set bg DA627D # blush
                case visual
                    set letter V
                    set bg 9A348E # plum
                case replace replace_one
                    set letter R
                    set bg CC3802 # tan
            end
            # Enter redraws the finished prompt without the pill (see the binding below)
            if set -q __vi_pill_hide
                set -e __vi_pill_hide
                _omp_fish_prompt
                return
            end
            set -l pill (set_color $bg)(set_color -b $bg FFFFFF --bold)$letter(set_color normal)(set_color $bg)(set_color normal)' '
            _omp_fish_prompt | string collect | string replace -r '(\e\[[0-9;]*m)❯' "$pill\$1❯"
        end
        # Only the prompt being typed in shows the pill; old prompts above lose it.
        for mode in default insert
            bind -M $mode enter 'set -g __vi_pill_hide 1; commandline -f repaint execute'
        end
    end

    # Auto-start herdr (persistent server; attaches). Skip inside herdr or tmux.
    if command -q herdr; and not set -q HERDR_PANE_ID; and not set -q TMUX
        herdr
    end
end

# Local overrides
test -f ~/.config/fish/local.fish; and source ~/.config/fish/local.fish
