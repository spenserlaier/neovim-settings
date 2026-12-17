function opi --description 'Fuzzy-find documents and open them in the default viewer'
    set -l initial_query (string join ' ' $argv)
    # Paths reach the opener as single arguments, so spaces and quotes in
    # book titles need no escaping. xdg-open takes one file per call.
    set -l open_command 'for f in {+}; do xdg-open "$f" >/dev/null 2>&1 & done'
    if test (uname) = Darwin
        set open_command 'open {+}'
    end

    # Enter keeps the picker open, so several books can be opened in turn.
    fd --type f --extension pdf --extension epub --extension djvu --extension mobi --extension cbz \
        | vi_fzf --multi \
        --with-shell 'sh -c' \
        --query "$initial_query" \
        --prompt 'open> ' \
        --header 'Enter: open · Tab: mark several · Ctrl-/: preview' \
        --bind "enter:execute-silent($open_command)+clear-selection" \
        --bind 'tab:toggle-out,shift-tab:toggle-in' \
        --bind 'ctrl-/:toggle-preview' \
        --preview 'case {} in
            *.[pP][dD][fF]) pdfinfo {} 2>/dev/null | head -n 12; echo; pdftotext -l 2 -layout {} - 2>/dev/null | head -n 80 ;;
            *) ls -lh {} ;;
        esac' \
        --preview-window 'right,60%,border-left,<100(down,60%,border-top)'
end
