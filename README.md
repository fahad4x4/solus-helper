# sol — Solus OS terminal helper

![License: MIT](https://img.shields.io/badge/license-MIT-green) ![Bash](https://img.shields.io/badge/bash-4%2B-blue) ![Solus](https://img.shields.io/badge/Solus-eopkg-5294e2)

**English** · [العربية](#العربية)

One short command, `sol`, for everyday Solus work in the terminal: install, search, update, roll back, repair and clean — without remembering eopkg's options. Type `sol` alone for a numbered menu. Speaks Arabic and English.

### Install

```bash
git clone https://github.com/fahad4x4/solus-helper.git
cd solus-helper
./install.sh        # copies sol to /usr/local/bin (creates it if missing)
```

Target another directory with `./install.sh DIR`. When `/usr/local/bin` is not writable and sudo is unavailable, the script falls back to `~/.local/bin` and tells you if that directory is not on your `PATH`.

### Usage

| Command | What it does |
|---|---|
| `sol` | Interactive menu |
| `sol i vlc gimp` | Install packages |
| `sol rm vlc` | Remove packages |
| `sol s video` | Search packages |
| `sol info vlc` | Package details |
| `sol f /usr/bin/vim` | Which package owns a file |
| `sol ls [word]` | Installed packages (optionally filtered) |
| `sol c` | Refresh repos and list available updates |
| `sol up` | Update the system and Flatpak apps |
| `sol h [N]` | Last N operations |
| `sol rollback NUM` | Return the system to operation NUM |
| `sol clean` | Remove orphaned packages and the package cache |
| `sol fix` | Clear stale locks, rebuild the database, finish pending config, check files |
| `sol reinstall NAME` | Reinstall a broken package |
| `sol repos` | List repositories |
| `sol devel` | Install build tools (`system.devel`) |
| `sol sysinfo` | System summary |

Add `-y` to answer yes automatically: `sol -y up`.
Every real command is printed before it runs, so you learn eopkg as you go.

**Language:** Arabic when `LANG` starts with `ar`. Force it with `SOL_LANG=ar sol` or `SOL_LANG=en sol`. Set `NO_COLOR=1` to turn off colours.

### Notes

- `sudo` is asked for per command, so the menu keeps working even when the session has no `sudo` right now.
- Arabic is chosen from `SOL_LANG` or `LANG` (e.g. `LANG=ar_SA.UTF-8`). `bash -c 'sol'` and some `sudo` setups drop `LANG`, so `SOL_LANG=ar sol` is the reliable switch.
- `sol rollback NUM` asks for confirmation unless you pass `-y`.
- `sol help` and `sol version` work on any distro; everything else needs `eopkg`.
- Tested with a mock `eopkg`; please open an issue if anything behaves differently on your Solus install.

### License

Released under the [MIT License](LICENSE). Copyright © 2026 Fahad ALGhathbar (فهد الغثبر).

---

<div dir="rtl">

## العربية

أمر واحد قصير اسمه `sol` لشغلك اليومي على Solus من الطرفية: تثبيت، بحث، تحديث، رجوع لتحديث سابق، إصلاح وتنظيف، بدون ما تحفظ خيارات eopkg. اكتب `sol` لحاله تطلع لك قائمة مرقّمة. يدعم العربي والإنجليزي.

### التثبيت

```bash
git clone https://github.com/fahad4x4/solus-helper.git
cd solus-helper
./install.sh
```

لتحديد مجلد آخر: `./install.sh DIR`. وإذا كان `/usr/local/bin` غير قابل للكتابة وما فيه `sudo`، يستخدم السكربت `~/.local/bin` وينبّهك إذا لم يكن في `PATH`.

### الأوامر

| الأمر | وش يسوي |
|---|---|
| `sol` | قائمة تفاعلية |
| `sol i vlc gimp` | تثبيت برامج |
| `sol rm vlc` | حذف برنامج |
| `sol s video` | بحث عن برنامج |
| `sol info vlc` | تفاصيل البرنامج |
| `sol f /usr/bin/vim` | أي حزمة فيها هذا الملف |
| `sol ls [كلمة]` | البرامج المثبتة |
| `sol c` | فحص التحديثات المتوفرة |
| `sol up` | تحديث النظام وتطبيقات Flatpak |
| `sol h [عدد]` | آخر العمليات |
| `sol rollback رقم` | ترجيع النظام لعملية سابقة (يسأل للتأكيد إلا مع `-y`) |
| `sol clean` | حذف الحزم اليتيمة وتنظيف الذاكرة المؤقتة |
| `sol fix` | إصلاح قاعدة الحزم والأقفال العالقة وفحص الملفات |
| `sol reinstall اسم` | إعادة تثبيت حزمة معطوبة |
| `sol repos` | عرض المستودعات |
| `sol devel` | تثبيت أدوات البرمجة |
| `sol sysinfo` | ملخص النظام |

أضف `-y` للموافقة التلقائية: `sol -y up`. وكل أمر حقيقي ينطبع قبل تنفيذه، فتتعلم eopkg وأنت تستخدمه.

**اللغة:** عربي تلقائياً إذا كان `LANG` يبدأ بـ `ar`، أو اختر بنفسك: `SOL_LANG=ar sol`.

### الرخصة

المشروع منشور برخصة [MIT](LICENSE). حقوق النشر © 2026 فهد الغثبر (Fahad ALGhathbar).

</div>
