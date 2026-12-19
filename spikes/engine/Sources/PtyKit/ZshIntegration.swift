// Our zsh integration, loaded through ZDOTDIR. MIT, written from scratch for this project
// (not derived from Ghostty's or kitty's GPLv3 scripts).
//
// What it sends per prompt:
//   OSC 133 ; D ; <exit>   after a command (only when one ran)
//   OSC 7 ; file://host/path   the cwd, percent-encoded, control characters removed
//   OSC 133 ; A            prompt start (printed in precmd)
//   OSC 133 ; B            end of prompt (appended to PS1 inside %{ %})
//   OSC 133 ; C            command output starts (preexec)

import Foundation

public enum ZshIntegration {
    /// Holds the user's own ZDOTDIR while ours is active.
    public static let savedZDOTDIRVariable = "MACTERM_USER_ZDOTDIR"
    public static let directoryVariable = "MACTERM_INTEGRATION_DIR"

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

    # 2. The user's .zshenv first, as zsh would have read it.
    if [[ -r "${ZDOTDIR:-$HOME}/.zshenv" ]]; then
      builtin source "${ZDOTDIR:-$HOME}/.zshenv"
    fi

    # 3. Prompt marks, interactive shells only, once.
    if [[ -o interactive && -z ${_mt_loaded-} ]]; then
      typeset -g _mt_loaded=1
      typeset -gi _mt_status=0 _mt_running=0

      # ESC ] <payload> ESC \
      _mt_osc() { builtin print -rn -- $'\e]'"$1"$'\e\\' }

      # OSC 7 with the path percent-encoded byte by byte; control characters removed first.
      _mt_cwd() {
        emulate -L zsh
        local p=${PWD//[[:cntrl:]]/} out= ch
        setopt no_multibyte
        local -i i
        for (( i = 1; i <= ${#p}; i++ )); do
          ch=${p[i]}
          case $ch in
            ([A-Za-z0-9/._~-]) out+=$ch ;;
            (*) out+=%${(l:2::0:)$(( [##16] #ch ))} ;;
          esac
        done
        _mt_osc "7;file://${HOST}${out}"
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
        _mt_osc "133;A"
        if [[ $PS1 != *$'\e]133;B'* ]]; then
          PS1=$PS1$'%{\e]133;B\e\\%}'
        fi
      }

      _mt_preexec() {
        _mt_osc "133;C"
        _mt_running=1
      }

      # Install at the first prompt, after .zshrc and its themes have added their hooks,
      # so our status hook runs first and our marks run last.
      _mt_install() {
        precmd_functions=(${precmd_functions:#_mt_install})
        precmd_functions=(_mt_keep_status ${precmd_functions:#_mt_keep_status} _mt_precmd)
        preexec_functions+=(_mt_preexec)
        _mt_precmd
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
