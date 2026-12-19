// Our zsh integration, loaded through ZDOTDIR. MIT, written from scratch for this project
// (not derived from Ghostty's or kitty's GPLv3 scripts).
//
// What it sends per prompt:
//   OSC 133 ; D ; <exit>   after a command (only when one ran)
//   OSC 7 ; file://host/path   the cwd, percent-encoded, control characters removed
//   OSC 133 ; A            prompt start (put in front of PS1 inside %{ %})
//   OSC 133 ; B            end of prompt (appended to PS1 the same way)
//                          A travels in PS1 and not in precmd: on a resize libghostty clears from A to the
//                          cursor and zsh draws only PS1 again. Lines a theme prints itself in precmd must
//                          stay outside, and a redrawn prompt must carry its mark again. One theme that does
//                          this, oh-my-zsh's "bureau", is adopted: its line moves into PS1 and follows the width.
//   OSC 133 ; C ; cmdline_url=<command>   command output starts (preexec); the first 200 characters
//                          of the command, percent-encoded. Left out for a command typed with a
//                          leading space, the zsh way to keep one out of the history.
//
// What it takes once: MACTERM_PREFILL, text for the first command line (a restored tab where Claude Code
// ran gets `claude --continue`). Read and removed from the environment first thing, put on the line when
// the first prompt's line editor starts (a one-shot zle-line-init, the user's own run first and put back),
// never run: the user presses Return or edits it. Only when nothing was typed before that prompt: keys
// typed while the shell started would land after the text, and their Return would run both. Not with
// `print -z`, whose text goes in front of keys typed ahead.

import Foundation

public enum ZshIntegration {
    /// Holds the user's own ZDOTDIR while ours is active.
    // Environment variable names. l10n-scan: off
    public static let savedZDOTDIRVariable = "MACTERM_USER_ZDOTDIR"
    public static let directoryVariable = "MACTERM_INTEGRATION_DIR"
    /// Text for the first command line, never run (restored tabs).
    public static let prefillVariable = "MACTERM_PREFILL"
    // l10n-scan: on

    public static let zshenv = #"""
    # mac-terminal zsh integration. MIT. Written from scratch for mac-terminal.
    # zsh reads this file because our terminal sets ZDOTDIR to its folder.

    # 1. Put the user's ZDOTDIR back, so zsh goes on to read their own
    #    .zprofile, .zshrc and .zlogin exactly as it normally would.
    if [[ -n ${MACTERM_USER_ZDOTDIR-} ]]; then
      builtin export ZDOTDIR="$MACTERM_USER_ZDOTDIR"
    else
      builtin unset ZDOTDIR
    fi
    builtin unset MACTERM_USER_ZDOTDIR MACTERM_INTEGRATION_DIR

    # The first command line's text, if any: kept in a variable of this shell only, so no program started
    # from it (and no other shell) sees it.
    typeset -g _mt_prefill=${MACTERM_PREFILL-}
    builtin unset MACTERM_PREFILL

    # 2. The user's .zshenv first, as zsh would have read it.
    if [[ -r "${ZDOTDIR:-$HOME}/.zshenv" ]]; then
      builtin source "${ZDOTDIR:-$HOME}/.zshenv"
    fi

    # 3. Prompt marks, interactive shells only, once.
    if [[ -o interactive && -z ${_mt_loaded-} ]]; then
      typeset -g _mt_loaded=1
      typeset -gi _mt_status=0 _mt_running=0
      typeset -g _mt_lead= _mt_clock=

      # ESC ] <payload> ESC \
      _mt_osc() { builtin print -rn -- $'\e]'"$1"$'\e\\' }

      # REPLY = $1 percent-encoded byte by byte; control characters become spaces first.
      _mt_encode() {
        emulate -L zsh
        local p=${1//[[:cntrl:]]/ } ch
        REPLY=
        setopt no_multibyte
        local -i i
        for (( i = 1; i <= ${#p}; i++ )); do
          ch=${p[i]}
          case $ch in
            ([A-Za-z0-9/._~-]) REPLY+=$ch ;;
            (*) REPLY+=%${(l:2::0:)$(( [##16] #ch ))} ;;
          esac
        done
      }

      _mt_cwd() {
        local REPLY
        _mt_encode "$PWD"
        _mt_osc "7;file://${HOST}${REPLY}"
      }

      # First precmd hook: keep the exit status before other hooks change it.
      _mt_keep_status() { _mt_status=$? }

      # Last precmd hook.
      _mt_precmd() {
        if (( _mt_running )); then
          _mt_osc "133;D;$_mt_status"
          _mt_running=0
        fi
        _mt_cwd
        if [[ $PS1 != *$'\e]133;B'* ]]; then
          PS1=$'%{\e]133;A\e\\%}'$_mt_lead$PS1$'%{\e]133;B\e\\%}'
        fi
      }

      _mt_preexec() {
        local REPLY=
        if [[ -n $1 && $1 != ' '* ]]; then
          _mt_encode "${1:0:200}"
          _mt_osc "133;C;cmdline_url=$REPLY"
        else
          _mt_osc "133;C"
        fi
        _mt_running=1
      }

      # oh-my-zsh's "bureau" prints its first line in precmd, as wide as the window. zsh cannot draw such a line again,
      # so it stays wrapped after a resize. Here it becomes the first line of PS1; the clock keeps the prompt's time.
      _mt_adopt_theme() {
        [[ -o prompt_subst && ${functions[bureau_precmd]-} == *'print -rP "$_1LEFT$_1SPACES$_1RIGHT"'* ]] || return 0
        bureau_precmd() {
          _mt_clock=${(%):-%*}
          builtin print
        }
        _mt_header() {
          local right=${_1RIGHT//\%\*/$_mt_clock}
          builtin print -rn -- "$_1LEFT$(get_space "$_1LEFT" "$right")$right"
        }
        _mt_clock=${(%):-%*}
        _mt_lead='$(_mt_header)'$'\n'
      }

      # Install at the first prompt, after .zshrc and its themes have added their hooks,
      # so our status hook runs first and our marks run last.
      _mt_install() {
        precmd_functions=(${precmd_functions:#_mt_install})
        precmd_functions=(_mt_keep_status ${precmd_functions:#_mt_keep_status} _mt_precmd)
        preexec_functions+=(_mt_preexec)
        _mt_adopt_theme
        _mt_precmd
        # The first prompt's command line, once; never run.
        if [[ -n $_mt_prefill ]]; then
          if [[ ${widgets[zle-line-init]-} == user:* ]]; then
            builtin zle -A zle-line-init _mt_user_line_init
          fi
          builtin zle -N zle-line-init _mt_prefill_line
        fi
      }

      # zle-line-init of the first prompt only: the user's own first, then put back. The text goes on the line
      # only when nothing was typed ahead (PENDING: bytes waiting on the terminal; KEYS_QUEUED_COUNT: keys
      # zle holds) and the line is empty; else it is dropped.
      _mt_prefill_line() {
        if (( ${+widgets[_mt_user_line_init]} )); then
          builtin zle -A _mt_user_line_init zle-line-init
          builtin zle _mt_user_line_init -- "$@"
        else
          builtin zle -D zle-line-init
        fi
        if [[ -n $_mt_prefill && -z $BUFFER ]] && (( PENDING == 0 && ${KEYS_QUEUED_COUNT:-0} == 0 )); then
          BUFFER=$_mt_prefill
          CURSOR=${#BUFFER}
        fi
        _mt_prefill=
      }
      typeset -ga precmd_functions preexec_functions
      precmd_functions+=(_mt_install)
    fi
    """#

    /// Writes `.zshenv` into `directory` (created if needed) and returns the directory path.
    /// Cheap and idempotent: call it before every spawn so a cleaned temp folder is recreated.
    @discardableResult
    public static func install(in directory: URL) throws -> String {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let file = directory.appendingPathComponent(".zshenv")
        let data = Data(zshenv.utf8)
        if (try? Data(contentsOf: file)) != data {
            try data.write(to: file, options: .atomic)
        }
        return directory.path
    }

    /// Default location: a per-user temp folder named after our bundle id.
    public static var defaultDirectory: URL {
        FileManager.default.temporaryDirectory
            .appendingPathComponent("works.halil.terminal", isDirectory: true)
            .appendingPathComponent("zsh-integration", isDirectory: true)
    }
}
