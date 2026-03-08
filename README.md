<div align="center">

```
██████╗  █████╗ ███╗   ██╗██████╗ ██╗    ██╗██╗ ██████╗███████╗██╗  ██╗
██╔══██╗██╔══██╗████╗  ██║██╔══██╗██║    ██║██║██╔════╝██╔════╝██║  ██║
██████╔╝███████║██╔██╗ ██║██║  ██║██║ █╗ ██║██║██║     ███████╗███████║
██╔══██╗██╔══██║██║╚██╗██║██║  ██║██║███╗██║██║██║     ╚════██║██╔══██║
██████╔╝██║  ██║██║ ╚████║██████╔╝╚███╔███╔╝██║╚██████╗███████║██║  ██║
╚═════╝ ╚═╝  ╚═╝╚═╝  ╚═══╝╚═════╝  ╚══╝╚══╝ ╚═╝ ╚═════╝╚══════╝╚═╝  ╚═╝
```

**Real-time bandwidth monitor — GNOME Shell extension**

[![GNOME Shell](https://img.shields.io/badge/GNOME_Shell-45%2B-4A86CF?logo=gnome&logoColor=white)](https://extensions.gnome.org)
[![License](https://img.shields.io/badge/license-GPL--3.0-green)](LICENSE)
[![Version](https://img.shields.io/badge/version-1.0-blue)](#)

</div>

---

## ✦ What it does

Bandwicsh adds a compact, always-visible widget to the **top-right corner** of your GNOME panel showing:

| Element | Description |
|---|---|
| 📶 **Wi-Fi icon** | Live signal strength (Excellent / Good / OK / Weak / None) — switches to wired icon on Ethernet |
| **↓ Mb/s** | Real-time download speed, updated every second |
| **↑ Mb/s** | Real-time upload speed, updated every second |

Click the widget to open a **popup** with:
- Active network interface name
- Peak download & upload speeds
- Reset peaks button

Speeds auto-scale: `Kb/s` → `Mb/s` → `Gb/s` depending on load.

---

## ◈ Preview

```
┌──────────────────────────────────────────────────────────────────┐
│  Activities                                      📶  ↓ 12.34 Mb/s│
│                                                      ↑  0.87 Mb/s│
└──────────────────────────────────────────────────────────────────┘
```

---

## ⚡ Quick Install

### Option 1 — Shell script (recommended)

```bash
git clone https://github.com/zaz/zaz-bandwicsh.git
cd zaz-bandwicsh
chmod +x install.sh
./install.sh
```

> On **Wayland**, log out and back in after install.  
> On **X11**, press `Alt+F2`, type `r`, press `Enter` to reload the shell.

### Option 2 — `.deb` package (Ubuntu / Debian / Mint)

```bash
# Build
make deb

# Install
sudo dpkg -i dist/bandwicsh_1_all.deb

# Enable
gnome-extensions enable bandwicsh@zaz.gnome
```

### Option 3 — `.tar.gz` (any distro)

```bash
# Build
make tgz

# Extract & install
tar -xzf dist/bandwicsh_1.tar.gz -C ~/.local/share/gnome-shell/extensions/
mv ~/.local/share/gnome-shell/extensions/bandwicsh_1 \
   ~/.local/share/gnome-shell/extensions/bandwicsh@zaz.gnome

# Enable
gnome-extensions enable bandwicsh@zaz.gnome
```

### Option 4 — `make install` (developer)

```bash
make install   # copies directly to ~/.local/share/gnome-shell/extensions/
make reload    # disable + re-enable without logging out
```

---

## 🗑 Uninstall

```bash
# Script
./install.sh uninstall

# Or make
make uninstall

# Or dpkg
sudo dpkg -r bandwicsh
```

---

## ⚙ Requirements

| Requirement | Version |
|---|---|
| GNOME Shell | **45 or higher** |
| GLib / NetworkManager | bundled with GNOME |
| `dpkg-deb` | only for `.deb` build |

No external dependencies. No background daemons. Reads directly from `/sys/class/net/`.

---

## 🏗 Project structure

```
zaz-bandwicsh/
├── extension/
│   ├── metadata.json       ← Extension identity & GNOME version targets
│   ├── extension.js        ← Main logic (ES module, GNOME 45+ style)
│   └── stylesheet.css      ← Panel widget styling
├── packaging/
│   ├── control.in          ← Debian control template
│   └── postinst            ← Post-install helper message
├── Makefile                ← Build targets: install / deb / tgz / clean
├── install.sh              ← Zero-dependency installer
└── README.md
```

---

## 🔧 Build targets

```bash
make install     # Install to ~/.local/share/gnome-shell/extensions/
make uninstall   # Remove the extension
make deb         # Build dist/bandwicsh_1_all.deb
make tgz         # Build dist/bandwicsh_1.tar.gz
make dist        # Build both deb and tgz
make reload      # Reload the extension (X11 only, no logout needed)
make clean       # Remove dist/ directory
```

---

## 📖 How it works

1. **Interface detection** — Uses `NetworkManager` (via GObject introspection) to identify the active connection and its device interface (`eth0`, `wlp3s0`, etc.).
2. **Byte counters** — Reads `/sys/class/net/<iface>/statistics/rx_bytes` and `tx_bytes` once per second.
3. **Conversion** — `(Δbytes × 8) / 1 048 576 = Mb/s` (megabits, not megabytes).
4. **Wi-Fi strength** — Queries the active `NMAccessPoint` for signal strength (0–100) and picks the matching symbolic icon tier.

---

## 📜 License

[GPL-3.0](LICENSE) — free to use, modify and redistribute.

---

<div align="center">
Made with ♥ by <strong>zaz</strong>
</div>
