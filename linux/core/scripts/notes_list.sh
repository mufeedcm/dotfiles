#!/usr/bin/env bash

NOTES_DIR="$HOME/notes/btech"

[ -d "$NOTES_DIR" ] || { notify-send "notes_list" "No such directory: $NOTES_DIR"; exit 1; }

mapfile -t NOTE_LIST < <(
    find "$NOTES_DIR" \
        -not -path "*_comp/*" \
        -type f \( -iname "*.pdf" -o -iname "*.epub" -o -iname "*.djvu" \) \
        -printf "%P\n" | sort
)

[ ${#NOTE_LIST[@]} -eq 0 ] && { notify-send "notes_list" "No notes found in $NOTES_DIR"; exit 1; }

SELECTED=$(printf '%s\n' "${NOTE_LIST[@]}" | rofi -dmenu -i -p "Choose a note" -lines 20)

[ -z "$SELECTED" ] && exit 0

FULL_PATH="$NOTES_DIR/$SELECTED"

if [ ! -f "$FULL_PATH" ]; then
    notify-send "notes_list" "Selected file not found: $FULL_PATH"
    exit 1
fi

case "${FULL_PATH,,}" in
    *.epub)
        koreader "$FULL_PATH" >/dev/null 2>&1 & disown
        ;;
    *.pdf|*.djvu)
        GSK_RENDERER=gl zathura "$FULL_PATH" >/dev/null 2>&1 & disown
        ;;
    *)
        notify-send "notes_list" "Unsupported file type"
        exit 1
        ;;
esac
