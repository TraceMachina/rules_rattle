#!/bin/sh
# Protocol fixture only. Refuse unknown actions, especially proof requests.
set -eu
step=$1
shift
layouts=
exports=
inputs=
while [ "$#" -gt 0 ]; do
    case "$1" in
        --output) output=$2; shift ;;
        --crate-name) crate=$2; shift ;;
        --codegen-output) layouts=$2; shift ;;
        --export-output) exports=$2; shift ;;
        *.rti|*.rtc|*.rtg|*.rtb|*.rt|*.rs|*.rts|*.rto)
            test -s "$1"
            inputs="$inputs $1"
            ;;
    esac
    shift
done
case "$step" in
    interface)
        if [ "$crate" = app ]; then
            for file in answer.rti answer.rtc core.rti std.rti src/main.rs; do
                case "$inputs " in
                    *"/$file "*) ;;
                    *) echo "missing $file" >&2; exit 1 ;;
                esac
            done
        fi
        echo "$crate" > "$layouts" ;;
    bodies) echo "$crate" > "$exports" ;;
    object|mir) ;;
    link)
        case "$inputs" in *"/answer.rts"*) ;; *) exit 1 ;; esac
        printf '#!/bin/sh\necho fixture\n' > "$output"
        chmod +x "$output"
        exit 0 ;;
    *) echo "unexpected step $step" >&2; exit 1 ;;
esac
echo "$step $crate" > "$output"
