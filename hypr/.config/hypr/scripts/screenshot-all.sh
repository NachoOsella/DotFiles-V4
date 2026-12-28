#!/usr/bin/env bash
# Take a screenshot, save it, and copy it to the clipboard. Also copies text or a color from the screen.
# Usage:
#   screenshot-all.sh                         all monitors side by side
#   screenshot-all.sh monitor <name>          one monitor
#   screenshot-all.sh window                  the focused window
#   screenshot-all.sh --frozen <image> [<logical_w> <logical_h> <x> <y> <w> <h>]
#                                             a frame frozen by the Bloodshell overlay, optionally cropped
#   screenshot-all.sh --text <image> <logical_w> <logical_h> <x> <y> <w> <h>
#                                             copy the text found in that area (tesseract)
#   screenshot-all.sh color                   pick a pixel and copy its color (hyprpicker)
set -euo pipefail

directory="$HOME/Documents/imagenes/screenshots"
file="$directory/screenshot-$(date +%Y%m%d-%H%M%S-%3N).png"
# Fast zlib level: files are ~25% larger than grim's default but encode several times faster.
png_options=(-define png:compression-level=1)

fail() {
    notify-send -a Screenshot -u critical "Screenshot failed" "$1"
    exit 1
}

# Map a logical selection to pixels of the frozen frame: <image> <logical_w> <logical_h> <x> <y> <w> <h>.
crop_geometry() {
    local image_width image_height
    read -r image_width image_height < <(magick identify -format '%w %h\n' "$1") || return 1
    awk -v iw="$image_width" -v ih="$image_height" -v lw="$2" -v lh="$3" \
        -v x="$4" -v y="$5" -v w="$6" -v h="$7" 'BEGIN {
            sx = iw / lw
            sy = ih / lh
            cx = int(x * sx + 0.5)
            cy = int(y * sy + 0.5)
            cw = int(w * sx + 0.5)
            ch = int(h * sy + 0.5)
            if (cx + cw > iw) cw = iw - cx
            if (cy + ch > ih) ch = ih - cy
            printf "%dx%d+%d+%d", cw, ch, cx, cy
        }'
}

# Neither of these two saves a file.
case "${1:-all}" in
    --text)
        (( $# == 8 )) || exit 2
        command -v tesseract > /dev/null || fail "Install tesseract to copy text."
        crop=$(crop_geometry "${@:2}") || fail "Could not read the frozen frame."
        # Gray and twice the size: screen text is small for tesseract.
        text=$(magick "$2" -crop "$crop" +repage -colorspace Gray -resize 200% png:- \
            | tesseract stdin stdout -l eng+spa 2> /dev/null | sed '/^[[:space:]]*$/d') \
            || fail "Could not read the text."
        if [[ -z "$text" ]]; then
            notify-send -a Screenshot "No text found" "Nothing readable in that area."
            exit 0
        fi
        printf '%s' "$text" | wl-copy
        # The notification body is markup.
        preview=$(printf '%s' "${text:0:200}" | sed 's/&/\&amp;/g; s/</\&lt;/g; s/>/\&gt;/g')
        notify-send -a Screenshot "Text copied" "$preview"
        exit 0
        ;;
    color)
        command -v hyprpicker > /dev/null || fail "Install hyprpicker to pick colors."
        # Escape leaves it empty.
        color=$(hyprpicker --autocopy --format=hex) || exit 0
        [[ -z "$color" ]] || notify-send -a Screenshot "Color copied" "$color"
        exit 0
        ;;
esac

mkdir -p "$directory"

case "${1:-all}" in
    all)
        temp_dir=$(mktemp -d)
        trap 'rm -rf "$temp_dir"' EXIT
        mapfile -t monitors < <(hyprctl monitors -j | jq -r 'sort_by(.x, .y) | .[].name')
        (( ${#monitors[@]} > 0 )) || fail "No monitors found."
        images=()
        for monitor in "${monitors[@]}"; do
            images+=("$temp_dir/$monitor.ppm")
            grim -t ppm -o "$monitor" "${images[-1]}" &
        done
        wait || fail "Could not capture the displays."
        # Scale every monitor to the shortest height so they line up side by side.
        min_height=$(magick identify -format '%h\n' "${images[@]}" | sort -n | head -n 1)
        magick "${images[@]}" -resize "x$min_height" +append "${png_options[@]}" "$file" \
            || fail "Could not combine the displays."
        ;;
    monitor)
        grim -l 1 -o "$2" "$file" || fail "Could not capture $2."
        ;;
    window)
        geometry=$(hyprctl activewindow -j | jq -er 'select(.mapped) | "\(.at[0]),\(.at[1]) \(.size[0])x\(.size[1])"') \
            || fail "No window is focused."
        grim -l 1 -g "$geometry" "$file" || fail "Could not capture the window."
        ;;
    --frozen)
        if (( $# == 2 )); then
            magick "$2" "${png_options[@]}" "$file" || fail "Could not save the frozen frame."
        elif (( $# == 8 )); then
            crop=$(crop_geometry "${@:2}") || fail "Could not read the frozen frame."
            magick "$2" -crop "$crop" +repage "${png_options[@]}" "$file" || fail "Could not crop the frozen frame."
        else
            exit 2
        fi
        ;;
    *)
        exit 2
        ;;
esac

wl-copy --type image/png < "$file" || fail "Saved to $file but could not copy it to the clipboard."
# The notification waits for its button in the background, so the script exits as soon as the image is
# on the clipboard. Saving in the editor overwrites the file and copies it again.
(
    buttons=()
    command -v satty > /dev/null && buttons=(--action=edit=Edit)
    action=$(notify-send -a Screenshot -i "$file" "${buttons[@]}" "Screenshot copied" "$(basename "$file")")
    if [[ "$action" == edit ]]; then
        satty --filename "$file" --output-filename "$file" --copy-command wl-copy --early-exit
    fi
) > /dev/null 2>&1 &
