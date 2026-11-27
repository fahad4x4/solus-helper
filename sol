#!/usr/bin/env bash
# sol — a friendly terminal helper for Solus OS (eopkg)
# Author: Fahad ALGhathbar (فهد الغثبر) — MIT License
# https://github.com/fahad4x4/solus-helper

set -uo pipefail

VERSION="1.0.0"

# ---------- colours (off when not a terminal or NO_COLOR is set) ----------
if [[ -t 1 && -z "${NO_COLOR:-}" ]]; then
    G=$'\033[0;32m'; Y=$'\033[1;33m'; R=$'\033[0;31m'; B=$'\033[1;34m'; N=$'\033[0m'
else
    G=""; Y=""; R=""; B=""; N=""
fi

# ---------- language: Arabic when LANG starts with ar, or SOL_LANG=ar ----------
LANG_UI="${SOL_LANG:-${LANG:-en}}"
if [[ "$LANG_UI" == ar* ]]; then AR=1; else AR=0; fi
t() { if (( AR )); then printf '%s' "$2"; else printf '%s' "$1"; fi; }

say()  { echo -e "${G}==>${N} $*"; }
warn() { echo -e "${Y}!!${N} $*" >&2; }
die()  { echo -e "${R}xx${N} $*" >&2; exit 1; }

# ---------- checks ----------
command -v eopkg >/dev/null 2>&1 || die "$(t "eopkg not found. This tool is for Solus OS." "لم يتم العثور على eopkg. هذه الأداة لنظام Solus فقط.")"

SUDO=""
if (( EUID != 0 )); then
    command -v sudo >/dev/null 2>&1 || die "$(t "Run as root or install sudo." "شغّل الأداة كـ root أو ثبّت sudo.")"
    SUDO="sudo"
fi

ASSUME_YES=""
run()      { echo -e "${B}\$ $*${N}"; "$@"; }
run_root() { echo -e "${B}\$ ${SUDO:+sudo }$*${N}"; $SUDO "$@"; }

need_arg() { [[ -n "${1:-}" ]] || die "$(t "Missing argument. See: sol help" "ينقص اسم. شوف: sol help")"; }

# ---------- commands ----------
cmd_install() { need_arg "${1:-}"; run_root eopkg install $ASSUME_YES "$@"; }
cmd_remove()  { need_arg "${1:-}"; run_root eopkg remove $ASSUME_YES "$@"; }
cmd_search()  { need_arg "${1:-}"; run eopkg search "$@"; }
cmd_info()    { need_arg "${1:-}"; run eopkg info "$@"; }
cmd_file()    { need_arg "${1:-}"; run eopkg search-file "$@"; }
cmd_list()    { if [[ -n "${1:-}" ]]; then eopkg list-installed | grep -i -- "$1"; else run eopkg list-installed; fi; }
cmd_check_updates() {
    say "$(t "Refreshing repositories..." "تحديث قوائم المستودعات...")"
    run_root eopkg update-repo || die "$(t "Could not refresh repositories (internet?)" "تعذّر تحديث المستودعات (تأكد من الإنترنت)")"
    local ups; ups="$(eopkg list-upgrades 2>/dev/null)"
    if [[ -z "$ups" || "$ups" == *"No packages to upgrade"* ]]; then
        say "$(t "System is up to date." "النظام محدّث.")"
    else
        echo "$ups"
        say "$(t "Upgradable packages:" "عدد الحزم القابلة للتحديث:") $(grep -c . <<<"$ups")"
    fi
}
cmd_update() {
    run_root eopkg upgrade $ASSUME_YES || die "$(t "Upgrade failed." "فشل التحديث.")"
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
    warn "$(t "This returns the system to how it was at operation #$1." "هذا يرجّع النظام لحالته عند العملية رقم $1.")"
    run_root eopkg history -t "$1"
}
cmd_clean() {
    say "$(t "Removing orphaned packages..." "حذف الحزم اليتيمة غير المستخدمة...")"
    run_root eopkg remove-orphans $ASSUME_YES || warn "$(t "remove-orphans failed" "فشل حذف الحزم اليتيمة")"
    say "$(t "Clearing package cache..." "تنظيف ذاكرة الحزم المؤقتة...")"
    run_root eopkg delete-cache || warn "$(t "delete-cache failed" "فشل تنظيف الذاكرة المؤقتة")"
    if command -v flatpak >/dev/null 2>&1; then
        run flatpak uninstall --unused ${ASSUME_YES:+-y} || true
    fi
    say "$(t "Clean done." "انتهى التنظيف.")"
}
cmd_fix() {
    say "$(t "Removing stale locks and rebuilding the package database..." "إزالة الأقفال العالقة وإعادة بناء قاعدة بيانات الحزم...")"
    run_root eopkg clean
    run_root eopkg rebuild-db $ASSUME_YES || warn "$(t "rebuild-db failed" "فشل إعادة بناء القاعدة")"
    say "$(t "Finishing pending configuration..." "إكمال الإعدادات المعلّقة...")"
    run_root eopkg configure-pending || warn "$(t "configure-pending failed" "فشل إكمال الإعدادات")"
    say "$(t "Checking installed files (may take a while)..." "فحص ملفات الحزم المثبتة (قد يطول)...")"
    run_root eopkg check | grep -viE '(^|\s)OK$' || true
    if command -v usysconf >/dev/null 2>&1; then
        run_root usysconf run -f || warn "usysconf"
    fi
    say "$(t "Repair finished. Packages listed above as broken can be fixed with: sol reinstall NAME" "انتهى الإصلاح. أي حزمة ظهرت معطوبة أصلحها بـ: sol reinstall الاسم")"
}
cmd_reinstall() { need_arg "${1:-}"; run_root eopkg install --reinstall $ASSUME_YES "$@"; }
cmd_repos()  { run eopkg list-repo; }
cmd_devel()  { run_root eopkg install -c system.devel $ASSUME_YES; }
cmd_sysinfo() {
    # shellcheck disable=SC1091
    . /etc/os-release 2>/dev/null || true
    echo -e "${B}$(t "System" "النظام"):${N}  ${PRETTY_NAME:-Solus}"
    echo -e "${B}$(t "Kernel" "النواة"):${N}  $(uname -r)"
    echo -e "${B}$(t "Desktop" "سطح المكتب"):${N} ${XDG_CURRENT_DESKTOP:-?}"
    echo -e "${B}$(t "Uptime" "مدة التشغيل"):${N} $(uptime -p 2>/dev/null || true)"
    echo -e "${B}$(t "Packages" "عدد الحزم"):${N} $(eopkg list-installed 2>/dev/null | grep -c .)"
    echo -e "${B}$(t "Disk /" "القرص /"):${N} $(df -h / | awk 'NR==2{print $3" / "$2" ("$5")"}')"
    echo -e "${B}$(t "Memory" "الذاكرة"):${N} $(free -h | awk '/^Mem/{print $3" / "$2}')"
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

  -y   $(t "answer yes automatically" "موافقة تلقائية")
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
        echo; echo -e "${G}sol — Solus helper${N}"
        select _ in "${opts[@]}"; do
            local name names=()
            case "$REPLY" in
                1) cmd_check_updates ;;
                2) cmd_update ;;
                3) read -rp "$(t "Package name(s): " "اسم البرنامج: ")" -a names; (( ${#names[@]} )) && cmd_install "${names[@]}" ;;
                4) read -rp "$(t "Package name(s): " "اسم البرنامج: ")" -a names; (( ${#names[@]} )) && cmd_remove "${names[@]}" ;;
                5) read -rp "$(t "Search for: " "ابحث عن: ")" name; [[ -n "$name" ]] && cmd_search "$name" ;;
                6) cmd_history; read -rp "$(t "Operation number to roll back to (Enter to skip): " "رقم العملية للرجوع لها (Enter للتخطي): ")" name; [[ -n "$name" ]] && cmd_rollback "$name" ;;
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
if [[ "${1:-}" == "-y" ]]; then ASSUME_YES="-y"; shift; fi
cmd="${1:-}"; shift || true
case "$cmd" in
    "")            menu ;;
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
    version|-v|--version) echo "sol $VERSION" ;;
    *) warn "$(t "Unknown command:" "أمر غير معروف:") $cmd"; usage; exit 1 ;;
esac
