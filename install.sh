#!/usr/bin/env bash
# TadClip install with a paid code (spike: becomes install.sh). Asks for the code sent in LINE, gets this release's key
# (TC1 codes: from the Sheet's checker; TC2 codes: derived on this Mac, no server), downloads the encrypted release,
# checks it, then runs the usual installer on the unpacked copy. Only macOS's own tools: curl, LibreSSL, shasum, tar.
#   curl -fsSL <url>/install.sh | bash          or  TADCLIP_CODE=TC1-... bash install.sh
set -euo pipefail
# 12 Dec: 11 Dec's update died when its Terminal window closed mid-check (SIGHUP; exit 1, link put back, log cut at
# "keys", new folder left). Closing the window no longer stops an install: it finishes, and install-status.json says how
trap '' HUP
# and nothing writes to the terminal itself (bash 3.2: once it is gone, writes there fail or land in other files; the
# status file got the "installed" lines in the replay). Everything goes to a log file; tail shows it while the window is open
if [ -t 2 ]; then
  mkdir -p "$HOME/Library/Logs/TadClip"; OUTLOG="$HOME/Library/Logs/TadClip/install-run-$(date +%Y%m%d-%H%M%S).log"
  exec 3>&2 >>"$OUTLOG" 2>&1
  ( tail -n +1 -f "$OUTLOG" >&3 2>/dev/null & t=$!; while kill -0 $$ 2>/dev/null; do sleep 1; done; kill $t 2>/dev/null ) &
  exec 3>&-
fi
GATE=${TADCLIP_GATE:-https://script.google.com/macros/s/AKfycbxXamYyB1J4OK5soi3HYRau9bkKvSpzZuVZzevri_w09xKLPhL6OgvE4uG8lznqbOi4/exec}          # the Apps Script web app
META=${TADCLIP_META:-https://raw.githubusercontent.com/npnatt12/tadclip-assets/main/release.json}
INSTALL=${TADCLIP_INSTALLER:-}                                                     # the usual installer (local in tests)
CFG="$HOME/.config/tadclip"
say() { printf '%s\n' "$*" >&2 2>/dev/null || true; }   # a closed window must not stop the install or its cleanup
# 28 Nov: an AI app starts this install and can't see a window it opened, so every stage is also written to one small file
# it can read: ~/.config/tadclip/install-status.json (Windows: %APPDATA%\TadClip\install-status.json, same fields).
# Never the code. state: waiting-for-code | installing | installed | not-ready | failed
ST="$CFG/install-status.json"; step=start; version=""; bad_file=""; manifest=""; LOGW=${TADCLIP_WINDOW_LOG:-${OUTLOG:-$HOME/Library/Logs/TadClip}}   # the window's log, this run's log, or the folder the install log is in
status() { local e; e() { printf '%s' "$1" | LC_ALL=C tr -d '\000-\037"\\'; }
  (umask 077; mkdir -p "$CFG" && printf '{"state":"%s","version":"%s","step":"%s","file":"%s","reason":"%s","manifest":"%s","log":"%s","ready":"%s","updated":"%s"}\n' \
    "$1" "$(e "$version")" "$step" "$(e "$bad_file")" "$(e "${2:-}")" "$manifest" "$(e "$LOGW")" "$(e "${3:-}")" "$(date -u +%FT%TZ)" > "$ST.tmp" && mv -f "$ST.tmp" "$ST") 2>/dev/null || true; }
die() { say ""; say "✗ $1"; status failed "$1"; died=1; exit 1; }
# the package's own file list (tools/release/manifest.py): print every listed file that is missing or changed under DIR
verify() { [ "$(grep -c '^F ' "$1/.tadclip-manifest" 2>/dev/null)" -gt 0 ] 2>/dev/null || { echo .tadclip-manifest; return 0; }
  (cd "$1" && sed -n 's/^F \([0-9a-f]\{64\}\) /\1  /p' .tadclip-manifest | shasum -a 256 -c --quiet - 2>/dev/null) | sed -E 's/: FAILED( open or read)?$//'; }
whole() {   # DIR WHAT [ERRFILE CPRC]: stop, naming the first file, unless DIR holds every file of the package
  # this installer is shared by every release: a package from before the list (rc3.17 and older, a rollback) installs
  # with a note; a list that is there but doesn't match the files stops the install
  local b n
  if [ ! -f "$1/.tadclip-manifest" ]; then
    [ "$manifest" = absent ] || say "หมายเหตุ: แพ็กเกจรุ่นนี้ไม่มีรายการไฟล์ จึงไม่ได้ตรวจไฟล์ทีละไฟล์ · note: this package has no file list (.tadclip-manifest): files not checked"
    manifest=absent
    # round 2: with no list, cp's own errors are the only evidence, and a half copy must never go live (tidy() would then
    # rotate the good version out): any error stops here, before the switch, naming the file cp named
    [ "${4:-0}" != 0 ] || return 0   # round 3: cp's exit status, not stray stderr notes (the .ps1 counts error records only)
    b=$(sed -n 's/^cp: \(.*\): [^:]*$/\1/p' "$3" | sed -e "s#^$T/src/##" -e "s#^$1/##") || true
    [ -n "$b" ] || b="(cp exit ${4:-?}: $(head -1 "$3" 2>/dev/null))"
  else
    b=$(verify "$1") || true; [ -z "$b" ] && { manifest=checked; return 0; }
  fi
  # no pipes from $b: with many missing files, head closing early made printf die of SIGPIPE under pipefail (exit 141)
  n=$(grep -c '' <<<"$b") || true; bad_file=${b%%$'\n'*}
  head -20 <<<"$b" | sed 's/^/  ✗ /' >&2 || true
  if [ -n "${3:-}" ] && [ -s "$3" ]; then   # what cp itself said (disk full, a file in use)
    head -3 "$3" | sed 's/^/    /' >&2 || true
    grep -qi 'no space' "$3" && die "พื้นที่ไม่พอระหว่างคัดลอก CraftCut รุ่นเดิมยังอยู่ ลบไฟล์ที่ไม่ใช้แล้ววางคำสั่งเดิมอีกครั้ง · disk full while copying: $bad_file"
  fi
  die "ไฟล์ของ CraftCut $2ไม่ครบ: $bad_file$([ "$n" -gt 1 ] && echo " และอีก $((n-1)) ไฟล์") รุ่นเดิมยังอยู่ วางคำสั่งเดิมอีกครั้ง ถ้ายังไม่ได้ ส่งบรรทัดนี้ให้ทีมใน LINE · package file missing or changed: $bad_file"; }
# Check the target volume before saving credentials or downloading anything.
mac=$(sw_vers -productVersion 2>/dev/null || true)
[ "$(uname -sm)" = "Darwin arm64" ] && [ "${mac%%.*}" -ge 14 ] 2>/dev/null || die "เครื่องนี้ใช้ CraftCut ไม่ได้: ต้องเป็น Mac ชิป Apple (M1 ขึ้นไป) และ macOS 14 ขึ้นไป ยังไม่ได้ใช้รหัส"
D="$HOME/.claude/skills/tadclip"
need=8388608; [ ! -e "$D" ] || need=1048576
free=$(df -k "$HOME" | awk 'NR==2{print $4}')
[ "${free:-0}" -ge "$need" ] || die "พื้นที่ไม่พอ: ต้องว่างประมาณ 8 GB สำหรับติดตั้งครั้งแรก หรือ 1 GB สำหรับอัปเดต ลบไฟล์ที่ไม่ใช้ออก แล้ววางคำสั่งเดิมอีกครั้ง"
json() { sed -n "s/.*\"$1\": *\"\{0,1\}\([^\",}]*\).*/\1/p" <<<"$2" | head -1; }   # flat JSON we write ourselves

code=${TADCLIP_CODE:-$(cat "$CFG/code" 2>/dev/null || true)}
# PDPA (review 11-18): what the check-in sends, shown before the code is given; giving the code accepts it. Shown once more
# to earlier installs (no consent file yet), then recorded with the date
privacy="CraftCut จะส่งข้อมูลการใช้งานไปที่ระบบตรวจรหัสของทีม: ชื่อเครื่อง ระบบ (Mac/Windows) รุ่นโปรแกรม AI ที่ใช้ จำนวนคลิปที่ทำเสร็จ วันที่ทำคลิปแรก และข้อผิดพลาดล่าสุด เพื่อตรวจรหัส แจ้งอัปเดต และดูแลการใช้งาน ไม่ส่งคลิป เสียง หรือข้อความของคุณ · CraftCut sends usage data to our code checker: computer name, Mac/Windows, version, AI used, reels made, first-reel date and the last error, to check your code, offer updates and support you. Never your clips, voice or words."
[ -f "$CFG/consent" ] || { echo; echo "$privacy"; [ -n "$code" ] || echo "วางรหัสแล้วกด Enter = ยอมรับ · pasting your code and pressing Enter accepts this"; echo; }
# Thai digits to 0-9, then keep only A-Z 0-9 and "-": drops spaces, tabs and the zero-width/nbsp characters LINE pastes
clean() { printf '%s' "$1" | LC_ALL=C sed 's/๐/0/g;s/๑/1/g;s/๒/2/g;s/๓/3/g;s/๔/4/g;s/๕/5/g;s/๖/6/g;s/๗/7/g;s/๘/8/g;s/๙/9/g' |
          LC_ALL=C tr -cd 'A-Za-z0-9-' | tr a-z A-Z; }
bad="รหัสไม่ถูกต้อง ตรวจรหัสที่ได้ทาง LINE แล้วลองใหม่ (คัดลอกทั้งบรรทัด ขึ้นต้นด้วย TC1-)"
# 28 Nov: in class an AI app (Codex, Claude, Gemini) runs this line and has no terminal to ask in. Then this opens ONE
# Terminal window that runs the same installer: the buyer pastes the code there, the app reads install-status.json.
# TADCLIP_WINDOW=1 opens it even from a terminal, =0 never. TADCLIP_WINDOW_OPEN: how to open it (tests and CI only).
sq() { printf "'%s'" "$(printf '%s' "$1" | sed "s/'/'\\\\''/g")"; }   # shell-quote, keeping Thai letters whole (bash 3.2 printf splits them)
window() {
  local cmd="$CFG/CraftCut-install.command" self=${TADCLIP_SELF:-https://raw.githubusercontent.com/npnatt12/tadclip-assets/main/install.sh} run v
  mkdir -p "$CFG" "$HOME/Library/Logs/TadClip"; LOGW="$HOME/Library/Logs/TadClip/install-window-$(date +%Y%m%d-%H%M%S).log"
  # run from a file: that same file (copied: the app's temp folder may go); piped from curl: the same URL again
  if [ -f "${BASH_SOURCE[0]:-}" ] && grep -q TADCLIP_IN_WINDOW "${BASH_SOURCE[0]}" 2>/dev/null; then
    cp "${BASH_SOURCE[0]}" "$CFG/install-window.sh"; run="bash $(sq "$CFG/install-window.sh")"
  else run="curl -fsSL $(sq "$self") | bash"; fi
  { echo '#!/bin/bash'; echo '# CraftCut install window, opened by an AI app (tools/gate/gate-install.sh). Safe to delete.'
    # every TADCLIP_* setting the installers and setup.sh read (Windows: the window inherits them), never the code
    # and the other folders setup.sh / install_check.sh / ready.sh honour (Terminal starts a fresh login shell)
    for v in $(compgen -e | grep -E '^(TADCLIP_|CODEX_HOME$|XDG_CACHE_HOME$|HF_HOME$|HF_VERSION$|UV_CACHE_DIR$)'); do case "$v" in TADCLIP_CODE|TADCLIP_IN_WINDOW|TADCLIP_WINDOW|TADCLIP_WINDOW_OPEN|TADCLIP_WINDOW_LOG) continue;; esac
      printf 'export %s=%s\n' "$v" "$(sq "${!v}")"; done
    printf 'export TADCLIP_IN_WINDOW=1 TADCLIP_WINDOW_LOG=%s\n' "$(sq "$LOGW")"
    printf 'set -o pipefail; %s 2>&1 | tee -a %s\n' "$run" "$(sq "$LOGW")"
    echo 'echo; echo "ปิดหน้าต่างนี้ได้ แล้วกลับไปที่แอป AI · you can close this window"'; } > "$cmd"
  chmod 700 "$cmd"; step=window; status waiting-for-code "เปิดหน้าต่างติดตั้งแล้ว รอวางรหัส"
  if [ -n "${TADCLIP_WINDOW_OPEN:-}" ]; then "$TADCLIP_WINDOW_OPEN" "$cmd"; else open -a Terminal "$cmd"; fi || die "เปิดหน้าต่าง Terminal ไม่ได้: เปิดแอป Terminal เองแล้ววางบรรทัดติดตั้งอีกครั้ง"
  say "เปิดหน้าต่างติดตั้ง CraftCut แล้ว: วางรหัสที่ได้ทาง LINE ในหน้าต่างนั้นแล้วกด Enter · an install window is open: paste your code there"
  say "แอป AI: อ่านความคืบหน้าที่ $ST (state, step, reason, ready) · AI app: poll this file"
  printf '%s\n' "TADCLIP_WINDOW_OPENED status=$ST log=$LOGW"
  exit 0; }
if [ -z "$code" ] && [ -z "${TADCLIP_IN_WINDOW:-}" ] && [ "${TADCLIP_WINDOW:-}" != 0 ]; then
  { [ "${TADCLIP_WINDOW:-}" = 1 ] || ! { : </dev/tty; } 2>/dev/null; } && window
fi
if [ -z "$code" ]; then
  notty="ไม่มีรหัส CraftCut: เปิดแอป Terminal แล้ววางบรรทัดติดตั้งเองอีกครั้ง ระบบจะถามรหัส"   # an agent has no terminal; never paste the code into a chat
  step=code; status waiting-for-code
  { : </dev/tty; } 2>/dev/null || die "$notty"
  # 25 Nov: the code is not shown while pasting (buyers send screenshots of this window), the rest of a many-line paste
  # is read away so it never runs in Terminal, a code is found anywhere in the line, and it asks up to 3 times
  for try in 1 2 3; do
    printf 'วางรหัส CraftCut ที่ได้ทาง LINE แล้วกด Enter (รหัสจะไม่แสดงบนจอ) · paste your CraftCut code (hidden): ' >/dev/tty
    IFS= read -rs raw </dev/tty || die "$notty"; echo >/dev/tty
    while IFS= read -rs -t 1 _ </dev/tty; do :; done
    if [[ "$(clean "$raw")" =~ (TC1-[A-Z2-7]{13}|TC2-[0-9]{6}-[0-9A-F]{64})(-|$) ]]; then code=${BASH_REMATCH[1]}; break
    elif [[ "$raw" =~ ^[[:space:]]*# || "$raw" == *"curl "* || "$raw" == *install.sh* ]]; then
      echo "ที่วางคือบรรทัดติดตั้ง ไม่ใช่รหัส: เปิด LINE คัดลอกรหัสที่ขึ้นต้นด้วย TC1- หรือ TC2- แล้ววางที่นี่ · that was the install line, not your code" >/dev/tty
    elif [ "$try" -lt 3 ]; then echo "รหัสไม่ถูกต้อง ลองวางใหม่ (ขึ้นต้นด้วย TC1- หรือ TC2-) · not a code, try again ($try/3)" >/dev/tty; fi
  done
  [ -n "$code" ] || die "$bad"
  echo "✓ ได้รหัส ${code:0:4}… แล้ว · code received" >/dev/tty
fi
code=$(clean "$code")
step=check; status installing
# 10 Dec (Codex's test): from "installing" on, any stop says "failed", even before cleanup() takes over below (mktemp
# failing left "installing" and an AI app polling the status file waited forever). bash 3.2's $? = 0 after set -u counts as 1
trap 'rc=$?; [ "$rc" != 0 ] || rc=1; [ -n "${died:-}" ] || status failed "ติดตั้งยังไม่สำเร็จ (ขั้น $step, exit $rc) วางคำสั่งเดิมอีกครั้ง"; exit "$rc"' EXIT

case "$code" in
  TC1-*)   # the Sheet checks it: revocable, counted
    [[ "$code" =~ ^TC1-[A-Z2-7]{13}$ ]] || die "$bad"   # checked here first: a typo never reaches the checker
    # which computer: a random id made once per computer (kept in $CFG) + the computer's own name, for the seller's
    # code list. Nothing else about the computer is sent.
    cid=$(cat "$CFG/install-id" 2>/dev/null || true)
    [[ "$cid" =~ ^[A-Za-z0-9-]{8,64}$ ]] || { cid=$(uuidgen 2>/dev/null || true); [ -z "$cid" ] || (umask 077; mkdir -p "$CFG" && printf '%s\n' "$cid" > "$CFG/install-id"); }
    cname=$(scutil --get ComputerName 2>/dev/null || hostname 2>/dev/null || true)
    cname=$(printf '%s' "$cname" | LC_ALL=C tr -d '\000-\037"\\')   # stays valid JSON; the Sheet keeps it as text
    r=$(curl -fsSL -m 30 -H 'Content-Type: application/json' -d "{\"code\":\"$code\",\"id\":\"$cid\",\"name\":\"$cname\",\"os\":\"mac\"}" "$GATE" 2>/dev/null) ||
      die "เชื่อมต่อระบบตรวจรหัสไม่ได้ ลองวางบรรทัดเดิมอีกครั้งในอีกสักครู่ (ถ้ายังไม่ได้ ทักทีมใน LINE)"
    case "$r" in '{'*'"ok"'*) ;;   # Apps Script answers an HTML page when it fails (seen 12-13 Nov): not the buyer's code
      *) die "ระบบตรวจรหัสขัดข้องชั่วคราว ลองวางบรรทัดเดิมอีกครั้งในอีกสักครู่ (ถ้ายังไม่ได้ ทักทีมใน LINE)";; esac
    case "$(json ok "$r")" in
      true) key=$(json key "$r"); iv=$(json iv "$r"); sha=$(json sha256 "$r"); url=$(json url "$r"); until=$(json until "$r");;
      *) case "$(json why "$r")" in
           expired) die "รหัสนี้หมดอายุแล้ว (ใช้ได้ถึง $(json until "$r")) ต่ออายุได้โดยทักทีมใน LINE";;
           revoked) die "รหัสนี้ถูกยกเลิกแล้ว ทักทีมใน LINE";;
           norelease) die "CraftCut ยังไม่พร้อมให้ติดตั้งตอนนี้ (ทีมกำลังเตรียมรุ่นใหม่) ลองวางบรรทัดเดิมอีกครั้งในอีกสักครู่ ถ้ายังไม่ได้ ทักทีมใน LINE";;
           *) die "$bad";;
         esac;;
    esac;;
  TC2-*)   # no server: the code holds the key for its last month; earlier months come from hashing it
    # 10 Dec: both month parts are checked before the sum below. bash 3.2 skips the rest of a multi-line case on an
    # arithmetic error (10#TEST), so a bad code once downloaded anyway and exited 0; an empty month hashed 24,000 times
    [[ "$code" =~ ^TC2-20[0-9]{2}(0[1-9]|1[0-2])-[0-9A-F]{64}$ ]] || die "รหัสไม่ถูกต้อง ตรวจรหัสที่ได้ทาง LINE แล้วลองใหม่"
    E=$(cut -d- -f2 <<<"$code"); raw=$(cut -d- -f3 <<<"$code")
    m=$(curl -fsSL -m 30 "$META" 2>/dev/null) || die "ดาวน์โหลดข้อมูลรุ่นไม่ได้ ลองวางบรรทัดเดิมอีกครั้ง"
    month=$(json month "$m"); iv=$(json iv "$m"); sha=$(json sha256 "$m"); url=$(json url "$m"); until="${E:0:4}-${E:4:2}"
    [[ "$month" =~ ^20[0-9]{2}-(0[1-9]|1[0-2])$ ]] || die "ข้อมูลรุ่นไม่ครบ ลองวางบรรทัดเดิมอีกครั้งในอีกสักครู่ ถ้ายังไม่ได้ ทักทีมใน LINE"
    n=$(( (10#${E:0:4} * 12 + 10#${E:4:2}) - (10#${month:0:4} * 12 + 10#${month:5:2}) ))
    [ "$n" -ge 0 ] || die "รหัสนี้ใช้ได้ถึง ${E:0:4}-${E:4:2} แต่ CraftCut รุ่นนี้ออกเดือน $month: ต่ออายุได้โดยทักทีมใน LINE"
    k=$(tr A-F a-f <<<"$raw")
    [[ "$k" =~ ^[0-9a-f]{64}$ ]] || die "รหัสไม่ถูกต้อง ตรวจรหัสที่ได้ทาง LINE แล้วลองใหม่"
    while [ "$n" -gt 0 ]; do k=$(printf '%s' "$k" | xxd -r -p | shasum -a 256 | cut -c1-64); n=$((n - 1)); done; key=$k;;   # not seq: macOS seq 1 0 counts down
  *) die "รหัสไม่ถูกต้อง ตรวจรหัสที่ได้ทาง LINE แล้วลองใหม่ (ขึ้นต้นด้วย TC1- หรือ TC2-)";;
esac

# Resolve once above. Fetch checksums from that immutable release, never branch HEAD.
m=$(curl -fsSL -m 30 "${url%/*}/release.json" 2>/dev/null) || die "ดาวน์โหลดข้อมูลรุ่นไม่ได้ ลองวางคำสั่งเดิมอีกครั้ง"
[ "$(json url "$m")" = "$url" ] && [ "$(json sha256 "$m")" = "$sha" ] && [ "$(json iv "$m")" = "$iv" ] || die "ข้อมูลรุ่นไม่ตรงกัน รุ่นเดิมยังอยู่ ลองวางคำสั่งเดิมอีกครั้ง"
encsha=$(json ciphertext_sha256 "$m"); version=$(json version "$m")
[[ "$encsha" =~ ^[0-9a-f]{64}$ ]] && [[ "$version" =~ ^v[0-9][0-9A-Za-z.+-]*$ ]] || die "ข้อมูลตรวจไฟล์ของรุ่นนี้ไม่ครบ รุ่นเดิมยังอยู่ ทักทีมใน LINE"
step=download; status installing
CACHE="$HOME/.cache/tadclip"; cache_made=0; [ -d "$CACHE" ] || cache_made=1; mkdir -p "$CACHE"
enc="$CACHE/$encsha.enc"; part="$CACHE/$encsha.part"
checked() { [ -f "$1" ] && [ "$(shasum -a 256 "$1" | cut -c1-64)" = "$encsha" ]; }
if ! checked "$enc"; then
  rm -f "$enc"
  if ! checked "$part"; then
    say "ดาวน์โหลด CraftCut $version · ดาวน์โหลดที่ค้างจะทำต่อจากเดิม"
    if ! curl -fsSL --connect-timeout 20 --speed-limit 1024 --speed-time 60 -m 600 -C - -o "$part" "$url"; then
      die "ดาวน์โหลดไม่สำเร็จ รุ่นเดิมยังอยู่ วางคำสั่งเดิมอีกครั้งเพื่อดาวน์โหลดต่อ"
    fi
  fi
  checked "$part" || { rm -f "$part"; die "ไฟล์ดาวน์โหลดไม่ครบหรือเปลี่ยนไป รุ่นเดิมยังอยู่ วางคำสั่งเดิมอีกครั้ง"; }
  mv "$part" "$enc"
else
  say "✓ ใช้ไฟล์ $version ที่ตรวจสอบแล้ว ไม่ต้องดาวน์โหลดซ้ำ"
fi

T=$(mktemp -d); cache_rejected=0; stage=""; prior=""; switched=0; success=0; finished=0
cleanup() {
  rc=$?
  # 10 Dec: bash 3.2 runs this trap with $? = 0 after a set -u stop ("key: unbound variable"): only the last line of
  # the script counts as a finished install
  [ "$rc" != 0 ] || [ "$finished" = 1 ] || rc=1
  [ "$rc" = 0 ] || [ -n "${died:-}" ] || status failed "ติดตั้งยังไม่สำเร็จ (ขั้น $step, exit $rc) วางคำสั่งเดิมอีกครั้ง"
  if [ "$switched" = 1 ] && [ "$success" != 1 ]; then
    [ ! -L "$D" ] || rm "$D"
    if [ -n "$prior" ] && { [ -e "$prior" ] || [ -L "$prior" ]; }; then mv "$prior" "$D"; fi
    say "ติดตั้งยังไม่สำเร็จ คืนรุ่นเดิมแล้ว วางคำสั่งเดิมอีกครั้งเพื่อทำต่อ"
    # setup stops the app before its check and starts it only once the check passes: start the old one again
    [ -n "${TADCLIP_NO_START:-}" ] || [ ! -f "$HOME/Library/LaunchAgents/com.tadclip.app.plist" ] ||
      launchctl bootstrap "gui/$(id -u)" "$HOME/Library/LaunchAgents/com.tadclip.app.plist" 2>/dev/null || true
  fi
  [ -z "$stage" ] || [ "$success" = 1 ] || rm -rf "$stage"
  rm -rf "$T"
  [ -z "${OUTLOG:-}" ] || sleep 1   # tail shows the last lines before the prompt comes back
  if [ "$cache_rejected" = 1 ] && [ "$cache_made" = 1 ]; then
    rm -f "$enc" "$part"
    rmdir "$CACHE" "$HOME/.cache" 2>/dev/null || true
  fi
  return "$rc"
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
/usr/bin/openssl enc -d -aes-256-cbc -K "$key" -iv "$iv" -in "$enc" -out "$T/r.tgz" 2>/dev/null &&
  [ "$(shasum -a 256 "$T/r.tgz" | cut -c1-64)" = "$sha" ] ||
  { cache_rejected=1; die "รหัสนี้เปิด CraftCut รุ่นนี้ไม่ได้ หรือไฟล์ดาวน์โหลดไม่ครบ รุ่นเดิมยังอยู่ ทักทีมใน LINE"; }
step=unpack; status installing
mkdir "$T/src" && tar -xzf "$T/r.tgz" -C "$T/src"
[ "$(cat "$T/src/.tadclip-version" 2>/dev/null)" = "$version" ] && [ -f "$T/src/.tadclip-paid" ] || die "เวอร์ชันในไฟล์ไม่ตรงกัน รุ่นเดิมยังอยู่ ทักทีมใน LINE"
whole "$T/src" "ที่แตกออกมา"   # 28 Nov: every file the package lists, before anything is copied

parent=$(dirname "$D"); mkdir -p "$parent"
# 28 Nov: Claude Code lists every folder in ~/.claude/skills that has a SKILL.md, so the old hidden stages
# (.tadclip-v0.5.0-rc3.12-…) and tadclip.previous-* showed up as more "tadclip" skills and an old one could be loaded.
# Versions now live beside the skills folder (same disk, so the switch stays one atomic rename); only the live link
# ~/.claude/skills/tadclip is in it. This version and the one before are kept; tidy() moves old layouts out.
V="$HOME/.claude/tadclip-versions"; mkdir -p "$V"
# before an old copy goes: what in it learned from the user (taste.json, styles/, people-rules, settings) and differs
# from the live copy is kept in $V/saved-<name> (an update carries only .env and the settings files forward)
keep_user() { local o=$1 r d="$V/saved-${1##*/}"
  (cd "$o" && find taste.json people-rules.json profile.json settings.json config.json .env styles -type f 2>/dev/null) |
    while IFS= read -r r; do cmp -s "$o/$r" "$D/$r" && continue; mkdir -p "$d/$(dirname "$r")" && cp -p "$o/$r" "$d/$r"; done; }
tidy() {
  local x n cur prev t
  for x in "$parent"/.tadclip-* "$parent"/tadclip.previous-* "$parent"/tadclip.failed-*; do
    { [ -e "$x" ] || [ -L "$x" ]; } || continue
    case "${x##*/}" in .tadclip-switch) continue;; esac
    if [ -L "$x" ]; then rm -f "$x"; continue; fi   # a link only names a folder; the folder is moved on its own
    n="$V/old-${x##*/}"; n="${n/old-./old-}"; [ ! -e "$n" ] || n="$n-$$"
    mv "$x" "$n" || continue
    # the previous version's link may name the folder just moved
    if [ -n "$prior" ] && [ -L "$prior" ] && [ "$(readlink "$prior")" = "$x" ]; then rm -f "$prior"; ln -s "$n" "$prior"; fi
  done
  cur=$(cd "$D" 2>/dev/null && pwd -P); prev=""; [ -z "$prior" ] || prev=$(cd "$prior" 2>/dev/null && pwd -P)
  for x in "$V"/*; do
    { [ -e "$x" ] || [ -L "$x" ]; } || continue
    case "$x" in "$V"/*) ;; *) continue;; esac
    [ "$x" = "$prior" ] && continue
    case "${x##*/}" in saved-*) continue;; esac
    if [ -L "$x" ]; then rm -f "$x"; continue; fi
    t=$(cd "$x" 2>/dev/null && pwd -P) || continue
    [ "$t" = "$cur" ] || [ "$t" = "$prev" ] || { keep_user "$x"; rm -rf "$x"; }
  done
  # the newest 3 saved-* folders stay (round 2: one per old copy otherwise grows forever)
  ls -1dt "$V"/saved-* 2>/dev/null | tail -n +4 | while IFS= read -r x; do case "$x" in "$V"/saved-*) rm -rf "$x";; esac; done
}
# A prior kill during the one-time directory-to-link migration can leave the old directory here.
journal="$parent/.tadclip-switch"
if [ -f "$journal" ] && [ ! -e "$D" ] && [ ! -L "$D" ]; then
  recovery=$(cat "$journal")
  case "$recovery" in "$D".previous-* | "$V"/previous-*) [ ! -d "$recovery" ] || mv "$recovery" "$D" ;; esac
fi
stage=$(mktemp -d "$V/$version-XXXXXX")
step=copy; status installing
cprc=0; cp -Rp "$T/src/." "$stage/" 2>"$T/copy.err" || cprc=$?   # what didn't copy is named by the check below
whole "$stage" "ที่คัดลอก" "$T/copy.err" "$cprc"
# Personal settings stay opaque. Projects, media and activation live outside this tree.
for state in .env profile.json settings.json config.json; do
  [ ! -e "$D/$state" ] || cp -p "$D/$state" "$stage/$state"
done
# Keep downloaded media and models while the new payload's files take priority. APFS clones avoid duplicating large
# caches. models (28 Nov): the face models setup.sh fetched; an update then needs no download (setup re-checks their sha256)
for assets in music sfx emoji models; do
  if [ -d "$D/library/$assets" ]; then
    while IFS= read -r -d '' asset; do
      relative=${asset#"$D/library/$assets/"}
      target="$stage/library/$assets/$relative"
      if [ ! -e "$target" ] && [ ! -L "$target" ]; then
        mkdir -p "$(dirname "$target")"
        { cp -cp "$asset" "$target" 2>/dev/null || cp -p "$asset" "$target"; } ||
          die "คัดลอกคลังสื่อไม่สำเร็จ รุ่นเดิมยังอยู่ ตรวจพื้นที่ว่างแล้ววางคำสั่งเดิมอีกครั้ง"
      fi
    done < <(find "$D/library/$assets" -type f -print0)
  fi
done
if [ -e "$D" ] || [ -L "$D" ]; then
  prior="$V/previous-$(date +%s)-$$"
  printf '%s\n' "$prior" > "$journal"
  if [ -L "$D" ]; then ln -s "$(readlink "$D")" "$prior"; else mv "$D" "$prior"; fi
fi
switched=1
# The link is made in the versions folder (same disk): mv then replaces the existing link atomically on macOS.
ln -s "$stage" "$V/.link-$$"
mv -fh "$V/.link-$$" "$D"
rm -f "$journal"
step=setup; status installing "ติดตั้งเครื่องมือ ประมาณ 10-30 นาที"
# </dev/null: under `curl | bash` the rest of this script IS stdin; a child that reads it would eat the lines below
if [ -n "$INSTALL" ]; then TADCLIP_SRC="$T/src" bash "$INSTALL" </dev/null; else TADCLIP_SRC="$T/src" bash "$D/install.sh" </dev/null; fi
success=1
tidy || true
mkdir -p "$CFG"
umask 077
[ -f "$CFG/code" ] || printf '%s\n' "$code" > "$CFG/code"
[ -f "$CFG/consent" ] || printf '%s %s\n' "$(date -u +%FT%TZ)" "$privacy" > "$CFG/consent"
[ -f "$CFG/until" ] || printf '%s\n' "$until" > "$CFG/until"
printf '%s\n' "$GATE" > "$CFG/gate"   # the app's check-in (app/hello.mjs) uses the same checker
# the install's stamp (sha256 of the code, not the code) and checker travel with the folder: a copy checks in as a copy
{ printf '%s' "$code" | shasum -a 256 | cut -c1-16 > "$D/.tadclip-stamp" && printf '%s\n' "$GATE" > "$D/.tadclip-gate"; } 2>/dev/null || true
say "✓ ติดตั้ง $version แล้ว · ใช้ได้ตลอด"
[ -z "$prior" ] || say "รุ่นก่อนยังเก็บไว้: $prior"
printf '%s\n' "TADCLIP_INSTALLED=$version"
say "กำลังเช็กความพร้อมก่อนเรียน รอสักครู่ · checking readiness"
step=ready; status installing
verdict=""
if [ -f "$D/scripts/ready.sh" ]; then
  bash "$D/scripts/ready.sh" --installer </dev/null | tee "$T/ready.out" || true   # a crashed check is a NOT READY line below, not an exit
  verdict=$(grep -E '^TADCLIP (NOT READY|READY|INSTALLED)' "$T/ready.out" | tail -1) || true
fi
if [ -z "$verdict" ]; then verdict="TADCLIP NOT READY · เช็กความพร้อมไม่สำเร็จ ส่งบรรทัดนี้ให้ทีมใน LINE · build $version"; printf '%s\n' "$verdict"; fi
step=done
case "$verdict" in "TADCLIP NOT READY"*) status not-ready "" "$verdict";; *) status installed "" "$verdict";; esac
finished=1
