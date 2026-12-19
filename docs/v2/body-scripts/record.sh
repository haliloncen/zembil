#!/bin/zsh
# One short recording of the frames of one process: record.sh <pid> <seconds> <out dir>
# Leaves display-surface-swap.xml and start.txt in <out dir>, and nothing else.
#
# Owner's rule (2026-12-17): recordings are short, they watch Zembil only, and the raw .ktrace is deleted after each one.
# xctrace never deletes it: it stays in the shared temporary folder, 60 MB and more per recorded second, whatever TMPDIR
# says and also with --attach. 45 forgotten ones had filled 270 GB.
PID=$1 SECONDS_WANTED=$2 DIR=$3 MOST=10
[[ -n "$DIR" ]] && kill -0 "$PID" 2>/dev/null || { echo "usage: record.sh <pid> <seconds> <out dir>" >&2; exit 1; }
(( SECONDS_WANTED <= MOST )) || { echo "at most $MOST s per recording" >&2; exit 1; }
mkdir -p "$DIR"; rm -rf "${DIR:?}/t.trace"
RAW=()
clean() {
  kill $XT 2>/dev/null && { sleep 2; kill -9 $XT 2>/dev/null; }
  rm -rf "${DIR:?}/t.trace"
  for f in $RAW; do rm -f "$f" && echo "deleted ${f:t}"; done
}
trap clean EXIT
trap 'exit 130' INT TERM
xcrun xctrace record --instrument Display --attach $PID --time-limit ${SECONDS_WANTED}s --no-prompt --output "$DIR/t.trace" > "$DIR/xctrace.log" 2>&1 & XT=$!
# The raw file is the one our own recorder holds open, so that nobody else's is ever touched.
for i in {1..300}; do
  kill -0 $XT 2>/dev/null || break
  for p in $XT $(pgrep -P $XT); do
    for f in ${(f)"$(lsof -Fn -p $p 2>/dev/null | sed -n 's/^n\(.*\/instruments[^/]*\.ktrace\)$/\1/p')"}; do RAW+=("$f"); done
  done
  RAW=(${(u)RAW})
  sleep 0.2
done
kill -0 $XT 2>/dev/null && { echo "xctrace hung while saving, recording dropped" >&2; exit 2; }
(( $#RAW )) || { echo "warning: the raw file was not seen; look for instruments*.ktrace in $TMPDIR" >&2; }
T=/trace-toc/run/data
xcrun xctrace export --input "$DIR/t.trace" --xpath "$T/table[@schema=\"display-surface-swap\"]" > "$DIR/display-surface-swap.xml" 2>/dev/null
xcrun xctrace export --input "$DIR/t.trace" --xpath "$T/table[@schema=\"time-info\"]" 2>/dev/null | grep -o '<mach-absolute-time id="2" fmt="[0-9]*' | cut -d'"' -f4 > "$DIR/start.txt"
[[ -s "$DIR/start.txt" ]]
