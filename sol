#!/usr/bin/env bash
# sol — a friendly terminal helper for Solus OS (eopkg)
# Author: Fahad ALGhathbar (فهد الغثبر) — MIT License
# https://github.com/fahad4x4/solus-helper

set -uo pipefail

VERSION="1.1.0"

# ---------- colours (off when not a terminal or NO_COLOR is set) ----------
if [[ -t 1 && -z "${NO_COLOR:-}" ]]; then
    G=$'\033[0;32m'; Y=$'\033[1;33m'; R=$'\033[0;31m'; B=$'\033[1;34m'; N=$'\033[0m'
else
    G=""; Y=""; R=""; B=""; N=""
fi

# ---------- language: Arabic when LANG starts with ar, or SOL_LANG=ar ----------
# Language: Arabic when SOL_LANG or LANG starts with "ar".
# Note: `bash -c ...` and `sudo` may drop LANG, so SOL_LANG is the reliable switch.
LANG_UI="${SOL_LANG:-${LANG:-en}}"
if [[ "$LANG_UI" == ar* ]]; then LANG_AR=1; else LANG_AR=0; fi
# LANG_AR (not AR) because AR is the system archiver command.
t() { if (( LANG_AR )); then printf '%s' "$2"; else printf '%s' "$1"; fi; }

# printf '%s\n', not echo -e: package names may contain \n, \t, \c, -n, ...
say()  { printf '%s==>%s %s\n' "$G" "$N" "$*"; }
warn() { printf '%s!!%s %s\n' "$Y" "$N" "$*" >&2; }
die()  { printf '%sxx%s %s\n' "$R" "$N" "$*" >&2; exit 1; }

# ---------- checks ----------
# Plain `sol help` / `sol version` / `sol sysinfo` work on any distro.
for _a in "$@"; do [[ "$_a" == "-y" ]] && continue; break; done
case "${_a:-}" in
    help|-h|--help|version|-v|--version) : ;;
    *) command -v eopkg >/dev/null 2>&1 || die "$(t "eopkg not found. This tool is for Solus OS." "لم يتم العثور على eopkg. هذه الأداة لنظام Solus فقط.")" ;;
esac
unset _a
ASSUME_YES=""
DRY_RUN=0
# flags: $ASSUME_YES goes last, as both eopkg and flatpak accept options anywhere.
# run() prints the command and then executes it; --dry-run stops after printing.
run() {
    printf '%s$ %s%s\n' "$B" "$*" "$N"
    (( DRY_RUN )) && return 0
    "$@"
}
run_priv() { if (( EUID == 0 )); then run "$@"; else run sudo "$@"; fi; }
sudo_if()  { if (( EUID == 0 )); then "$@"; else sudo "$@"; fi; }

need_arg() { [[ -n "${1:-}" ]] || die "$(t "Missing argument. See: sol help" "ينقص اسم. شوف: sol help")"; }

# Ask before anything destructive; -y and --dry-run skip the question.
confirm() {
    (( DRY_RUN )) && return 0
    [[ -n "$ASSUME_YES" ]] && return 0
    local ans
    warn "$1"
    read -rp "$(t "Continue? [y/N] " "متابعة؟ [y/N] ")" ans
    [[ "$ans" == [yY]* ]]
}

# ---------- commands ----------
cmd_install() { need_arg "${1:-}"; run_priv eopkg install -- "$@" $ASSUME_YES; }
cmd_remove()  {
    need_arg "${1:-}"
    confirm "$(t "About to remove: $*" "سيُحذف: $*")" || die "$(t "Cancelled." "أُلغي.")"
    run_priv eopkg remove -- "$@" $ASSUME_YES
}
cmd_search()  { need_arg "${1:-}"; run eopkg search -- "$@"; }
cmd_info()    { need_arg "${1:-}"; run eopkg info -- "$@"; }
cmd_file()    { need_arg "${1:-}"; run eopkg search-file -- "$@"; }
cmd_list()    { if [[ -n "${1:-}" ]]; then eopkg list-installed | grep -i -- "$1" || warn "$(t "Nothing installed matches: $1" "لا توجد حزمة مثبتة تطابق: $1")"; else run eopkg list-installed; fi; }
cmd_check_updates() {
    say "$(t "Refreshing repositories..." "تحديث قوائم المستودعات...")"
    run_priv eopkg update-repo || die "$(t "Could not refresh repositories (internet?)" "تعذّر تحديث المستودعات (تأكد من الإنترنت)")"
    local ups; ups="$(eopkg list-upgrades 2>/dev/null)"
    if [[ -z "$ups" || "$ups" == *"No packages to upgrade"* ]]; then
        say "$(t "System is up to date." "النظام محدّث.")"
    else
        echo "$ups"
        # "N packages to upgrade." when eopkg says so, otherwise count package rows
        if [[ "$ups" =~ ([0-9]+)[[:space:]]+packages?[[:space:]]+to[[:space:]]+upgrade ]]; then
            say "$(t "Upgradable packages:" "الحزم القابلة للتحديث:") ${BASH_REMATCH[1]}"
        else
            say "$(t "Upgradable packages:" "الحزم القابلة للتحديث:") $(grep -cE '^[[:space:]]*[A-Za-z0-9]' <<<"$ups")"
        fi
    fi
}
cmd_update() {
    run_priv eopkg upgrade $ASSUME_YES || die "$(t "Upgrade failed." "فشل التحديث.")"
    if command -v flatpak >/dev/null 2>&1; then
        say "$(t "Updating Flatpak apps..." "تحديث تطبيقات Flatpak...")"
        run flatpak update ${ASSUME_YES:+-y} || warn "$(t "Flatpak update failed" "فشل تحديث Flatpak")"
    fi
    say "$(t "Done. Reboot if the kernel or system libraries were updated." "تم. أعد التشغيل إذا تحدّثت النواة أو مكتبات النظام.")"
}
cmd_history() { run eopkg history -l "${1:-15}"; }
cmd_rollback() {
    need_arg "${1:-}"
    [[ "$1" =~ ^[0-9]+$ ]] || die "$(t "Give the operation number from: sol history" "اكتب رقم العملية من: sol history")"
    # history -t takes no -y; ask first instead of silently applying.
    confirm "$(t "This returns the system to how it was at operation #$1." "هذا يرجّع النظام لحالته عند العملية رقم $1.")" \
        || die "$(t "Cancelled." "أُلغي.")"
    run_priv eopkg history -t "$1"
}
cmd_clean() {
    confirm "$(t "This removes orphaned packages, the package cache and unused Flatpak runtimes." "هذا يحذف الحزم اليتيمة وذاكرة الحزم وبيئات Flatpak غير المستخدمة.")" \
        || die "$(t "Cancelled." "أُلغي.")"
    say "$(t "Removing orphaned packages..." "حذف الحزم اليتيمة غير المستخدمة...")"
    run_priv eopkg remove-orphans $ASSUME_YES || warn "$(t "remove-orphans failed" "فشل حذف الحزم اليتيمة")"
    say "$(t "Clearing package cache..." "تنظيف ذاكرة الحزم المؤقتة...")"
    run_priv eopkg delete-cache || warn "$(t "delete-cache failed" "فشل تنظيف الذاكرة المؤقتة")"
    if command -v flatpak >/dev/null 2>&1; then
        run flatpak uninstall --unused ${ASSUME_YES:+-y} || true
    fi
    say "$(t "Clean done." "انتهى التنظيف.")"
}
cmd_fix() {
    say "$(t "Migrating the old package database if needed..." "ترحيل قاعدة الحزم القديمة إن لزم...")"
    run_priv eopkg migrate
    say "$(t "Rebuilding the package database..." "إعادة بناء قاعدة بيانات الحزم...")"
    run_priv eopkg rebuild-db $ASSUME_YES || warn "$(t "rebuild-db failed" "فشل إعادة بناء القاعدة")"
    say "$(t "Finishing pending configuration..." "إكمال الإعدادات المعلّقة...")"
    run_priv eopkg configure-pending || warn "$(t "configure-pending failed" "فشل إكمال الإعدادات")"
    say "$(t "Checking installed files (may take a while)..." "فحص ملفات الحزم المثبتة (قد يطول)...")"
    # show broken/incomplete entries only; pipe status is swallowed, so grab the command's own status
    local report; report="$(sudo_if eopkg check 2>&1)"; local rc=$?
    printf '%s\n' "$report" | grep -vE '(^|\s)OK$' || true
    (( rc == 0 )) || warn "$(t "eopkg check reported problems (exit $rc)" "eopkg check وجد مشاكل (رمز الخروج $rc)")"
    if command -v usysconf >/dev/null 2>&1; then
        run_priv usysconf run -f || warn "$(t "usysconf failed" "فشل usysconf")"
    fi
    say "$(t "Repair finished. Packages listed above as broken can be fixed with: sol reinstall NAME" "انتهى الإصلاح. أي حزمة ظهرت معطوبة أصلحها بـ: sol reinstall الاسم")"
}
cmd_reinstall() { need_arg "${1:-}"; run_priv eopkg install --reinstall -- "$@" $ASSUME_YES; }
cmd_repos()  { run eopkg list-repo; }
cmd_version() {
    local osr=""
    # shellcheck disable=SC1091
    [[ -r /etc/os-release ]] && osr="$(. /etc/os-release 2>/dev/null; printf '%s' "${PRETTY_NAME:-}")"
    printf 'sol %s\n' "$VERSION"
    printf '%s: %s\n' "$(t "System" "النظام")" "${osr:-Solus}"
    if command -v eopkg >/dev/null 2>&1; then
        printf 'eopkg: %s\n' "$(eopkg --version 2>/dev/null | head -1)"
    else
        printf 'eopkg: %s\n' "$(t "not installed" "غير مثبت")"
    fi
    if command -v flatpak >/dev/null 2>&1; then
        printf 'flatpak: %s\n' "$(flatpak --version 2>/dev/null | head -1)"
    fi
}
cmd_devel()  { run_priv eopkg install -c system.devel $ASSUME_YES; }
cmd_sysinfo() {
    local osr=""
    # shellcheck disable=SC1091
    [[ -r /etc/os-release ]] && osr="$(. /etc/os-release 2>/dev/null; printf '%s' "${PRETTY_NAME:-}")"
    printf '%s%s:%s  %s\n' "$B" "$(t "System" "النظام")" "$N" "${osr:-Solus}"
    printf '%s%s:%s  %s\n' "$B" "$(t "Kernel" "النواة")" "$N" "$(uname -r)"
    printf '%s%s:%s %s\n' "$B" "$(t "Desktop" "سطح المكتب")" "$N" "${XDG_CURRENT_DESKTOP:-?}"
    printf '%s%s:%s %s\n' "$B" "$(t "Uptime" "مدة التشغيل")" "$N" "$(uptime -p 2>/dev/null || uptime)"
    printf '%s%s:%s %s\n' "$B" "$(t "Packages" "عدد الحزم")" "$N" "$(eopkg list-installed 2>/dev/null | grep -c .)"
    printf '%s%s:%s %s\n' "$B" "$(t "Disk /" "القرص /")" "$N" "$(df -h / | awk 'NR==2{print $3" / "$2" ("$5")"}')"
    printf '%s%s:%s %s\n' "$B" "$(t "Memory" "الذاكرة")" "$N" "$(free -h | awk '/^Mem/{print $3" / "$2}')"
}

usage() {
cat <<EOF
${G}sol ${VERSION}${N} — $(t "Solus OS terminal helper" "مساعد الطرفية لنظام Solus")

$(t "Usage" "الاستخدام"): sol [-y] <$(t "command" "أمر")> [$(t "args" "قيم")]
       sol            $(t "(no command opens the menu)" "(بدون أمر تفتح القائمة)")

  install|i  NAME...    $(t "install packages" "تثبيت حزم")
  remove|rm  NAME...    $(t "remove packages" "حذف حزم")
  search|s   WORD       $(t "search packages" "البحث عن حزمة")
  info       NAME       $(t "package details" "تفاصيل حزمة")
  file|f     PATH       $(t "which package owns a file" "أي حزمة فيها هذا الملف")
  list|ls    [WORD]     $(t "installed packages" "الحزم المثبتة")
  check|c               $(t "check for updates" "فحص التحديثات")
  update|up             $(t "update system + Flatpak" "تحديث النظام و Flatpak")
  history|h  [N]        $(t "last N operations" "آخر العمليات")
  rollback   NUM        $(t "undo back to an operation" "الرجوع لعملية سابقة")
  clean                 $(t "remove orphans + cache" "تنظيف الحزم اليتيمة والذاكرة المؤقتة")
  fix                   $(t "repair package database" "إصلاح قاعدة الحزم")
  reinstall  NAME...    $(t "reinstall packages" "إعادة تثبيت")
  repos                 $(t "list repositories" "عرض المستودعات")
  devel                 $(t "install build tools (system.devel)" "تثبيت أدوات البرمجة")
  sysinfo               $(t "system summary" "ملخص النظام")
  help | version

  -y   $(t "answer yes automatically (remove, clean, rollback)" "موافقة تلقائية (الحذف، التنظيف، الرجوع)")
  -n   $(t "dry run: print the commands without running them" "تجربة جافة: اطبع الأوامر دون تنفيذ")
  $(t "Language: Arabic follows LANG=ar_*, or force with SOL_LANG=ar / SOL_LANG=en" "اللغة: عربي تلقائياً مع LANG=ar_* أو اختر SOL_LANG=ar / SOL_LANG=en")
EOF
}

menu() {
    local opts=(
        "$(t "Check for updates" "فحص التحديثات")"
        "$(t "Update system" "تحديث النظام")"
        "$(t "Install a package" "تثبيت برنامج")"
        "$(t "Remove a package" "حذف برنامج")"
        "$(t "Search packages" "بحث عن برنامج")"
        "$(t "History / rollback" "السجل / الرجوع")"
        "$(t "Clean up" "تنظيف")"
        "$(t "Repair" "إصلاح")"
        "$(t "System info" "معلومات النظام")"
        "$(t "Quit" "خروج")"
    )
    local PS3; PS3="$(t "Choose a number: " "اختر رقم: ")"
    while true; do
        printf '\n%s%s%s\n' "$G" "$(t "sol — Solus helper" "sol — مساعد Solus")" "$N"
        select _ in "${opts[@]}"; do
            local name names=()
            case "$REPLY" in
                1) cmd_check_updates ;;
                2) cmd_update ;;
                3) read -rp "$(t "Package name(s): " "اسم البرنامج: ")" -a names; (( ${#names[@]} )) && { cmd_install "${names[@]}"; } ;;
                4) read -rp "$(t "Package name(s): " "اسم البرنامج: ")" -a names; (( ${#names[@]} )) && { cmd_remove "${names[@]}"; } ;;
                5) read -rp "$(t "Search for: " "ابحث عن: ")" name; [[ -n "$name" ]] && { cmd_search "$name"; } ;;
                6) cmd_history; read -rp "$(t "Operation number to roll back to (Enter to skip): " "رقم العملية للرجوع لها (Enter للتخطي): ")" name; [[ -n "$name" ]] && { cmd_rollback "$name"; } ;;
                7) cmd_clean ;;
                8) cmd_fix ;;
                9) cmd_sysinfo ;;
                10|q|Q) exit 0 ;;
                *) warn "$(t "Invalid choice" "اختيار غير صحيح")" ;;
            esac
            break
        done || exit 0
    done
}

# ---------- main ----------
while [[ "${1:-}" == -* ]]; do
    case $1 in
        -y)           ASSUME_YES="-y" ;;
        -n|--dry-run) DRY_RUN=1 ;;
        *)            break ;;
    esac
    shift || true
done
cmd="${1:-}"; shift || true
case "$cmd" in
    "")            if [[ -t 0 ]]; then menu; else usage; fi ;;
    install|i)     cmd_install "$@" ;;
    remove|rm)     cmd_remove "$@" ;;
    search|s)      cmd_search "$@" ;;
    info)          cmd_info "$@" ;;
    file|f)        cmd_file "$@" ;;
    list|ls)       cmd_list "$@" ;;
    check|c)       cmd_check_updates ;;
    update|up)     cmd_update ;;
    history|h)     cmd_history "$@" ;;
    rollback)      cmd_rollback "$@" ;;
    clean)         cmd_clean ;;
    fix)           cmd_fix ;;
    reinstall)     cmd_reinstall "$@" ;;
    repos)         cmd_repos ;;
    devel)         cmd_devel ;;
    sysinfo|info-system) cmd_sysinfo ;;
    help|-h|--help) usage ;;
    version|-v|--version) cmd_version ;;
    *) warn "$(t "Unknown command:" "أمر غير معروف:") $cmd"; usage; exit 1 ;;
esac
