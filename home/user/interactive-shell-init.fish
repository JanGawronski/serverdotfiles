set -g fish_greeting

function __restore_status
    return $argv[1]
end

if functions -q fish_prompt; and not functions -q __orig_fish_prompt
    functions -c fish_prompt __orig_fish_prompt

    function starship_transient_prompt_func
        set -g __is_transient_repaint 1
        printf '%s' "$__starship_history_line"
    end

    function fish_prompt
        set -l saved_status $status
        set -e __is_transient_repaint

        __restore_status $saved_status
        set -l lines (__orig_fish_prompt $argv)

        if set -q __is_transient_repaint
            set -e __is_transient_repaint
            string join \n -- $lines
        else
            set -g __starship_info_line (string replace -r "^\x1b\[[0-9]*J" "" -- "$lines[1]")
            set -g __starship_history_line (string replace -r "sudo cached " "" -- "$__starship_info_line")

            if set -q __starship_seen_prompt
                printf '\n'
            else
                set -g __starship_seen_prompt 1
            end

            set -l info_plain (string replace -ra "\x1b\[[0-9;]*[A-Za-z]" "" -- "$__starship_info_line" | string trim -r)
            set -l info_len (string length --visible -- "$info_plain")

            if test (count $lines) -ge 2; and test "$info_len" -lt 5
                string join "" -- $lines
            else
                string join \n -- $lines
            end
        end
    end

    function __starship_postexec_summary --on-event fish_postexec
        set -l saved_status $status
        set -l saved_pipestatus $pipestatus
        set -l saved_duration "$CMD_DURATION$cmd_duration"

        if string match -qr '^\s*clear\s*$' -- "$argv[1]"
            set -e __starship_seen_prompt
        end

        set -l duration_out (starship module cmd_duration --cmd-duration="$saved_duration")
        set -l status_out (starship module status --status="$saved_status" --pipestatus="$saved_pipestatus")
        set -l summary (string join "" -- $duration_out $status_out)

        if test -n "$summary"
            printf '%s\n' "$summary"
        end

        __restore_status $saved_status
    end
end
