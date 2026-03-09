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

[![GNOME Shell](https://img.shields.io/badge/GNOME_Shell-42%2B-4A86CF?logo=gnome&logoColor=white)](https://github.com/Achaire-Zogo/NetObserver-zaz)
[![License](https://img.shields.io/badge/license-GPL--3.0-brightgreen)](LICENSE)
[![Version](https://img.shields.io/badge/version-1.0-blue)](#)
[![Platform](https://img.shields.io/badge/platform-Linux-lightgrey?logo=linux)](https://github.com/Achaire-Zogo/NetObserver-zaz)

</div>

---

## ✦ What it does

**NetObserver** adds a compact, always-visible widget to the **top-right corner** of your GNOME panel — zero configuration, zero click, instant visibility.

| Element | Description |
|---|---|
| **↓ Mb/s** | Real-time download speed, refreshed every second |
| **↑ Mb/s** | Real-time upload speed, refreshed every second |

Click the widget to open a **popup** with:
- Active network interface name
- Peak download & upload recorded since last reset
- **Reset peaks** button

Speeds auto-scale intelligently: `Kb/s` → `Mb/s` → `Gb/s`

---

## ◈ Preview

```
┌──────────────────────────────────────────────────────────────────┐
│  Activities                                       ↓ 12.34 Mb/s  │
│                                                   ↑  0.87 Mb/s  │
└──────────────────────────────────────────────────────────────────┘
```

---

## ⚡ Installation

### Option 1 — Script (recommandé, tout automatique)

```bash
git clone https://github.com/Achaire-Zogo/NetObserver-zaz.git
cd NetObserver-zaz
chmod +x install.sh
./install.sh
```

L'installeur :
- ✅ Vérifie la version de GNOME Shell
- ✅ Copie l'extension
- ✅ Installe la commande globale `bandwicsh`
- ✅ Recharge GNOME Shell automatiquement *(X11)*
- ✅ Active l'extension — **rien d'autre à faire**

> **Wayland** : après l'install, déconnectez-vous et reconnectez-vous, puis lancez `bandwicsh enable`.

---

### Option 2 — Paquet `.deb` (Ubuntu / Debian / Linux Mint)

```bash
# Cloner le dépôt
git clone https://github.com/Achaire-Zogo/NetObserver-zaz.git
cd NetObserver-zaz

# Construire le .deb
make deb

# Installer
sudo dpkg -i dist/bandwicsh_1_all.deb

# Activer
gnome-extensions enable bandwicsh@zaz.gnome
```

---

### Option 3 — Archive `.tar.gz` (toute distro)

```bash
git clone https://github.com/Achaire-Zogo/NetObserver-zaz.git
cd NetObserver-zaz

# Construire l'archive
make tgz

# Extraire et installer
tar -xzf dist/bandwicsh_1.tar.gz -C ~/.local/share/gnome-shell/extensions/
mv ~/.local/share/gnome-shell/extensions/bandwicsh_1 \
   ~/.local/share/gnome-shell/extensions/bandwicsh@zaz.gnome

# Activer
gnome-extensions enable bandwicsh@zaz.gnome
```

---

### Option 4 — Développeur (`make`)

```bash
make install   # Installe dans ~/.local/share/gnome-shell/extensions/
make reload    # Désactive + réactive sans déconnexion (X11)
make clean     # Supprime le dossier dist/
```

---

## 🛠 Commande globale `bandwicsh`

Après installation, la commande `bandwicsh` est disponible depuis n'importe quel terminal :

```bash
bandwicsh enable      # Activer l'extension
bandwicsh disable     # Désactiver l'extension
bandwicsh status      # Afficher l'état actuel
bandwicsh uninstall   # Supprimer complètement NetObserver du système
```

---

## 🗑 Désinstallation

```bash
# Depuis n'importe où — supprime tout (extension + commande)
bandwicsh uninstall

# Ou depuis le dossier du projet
./install.sh uninstall

# Ou via dpkg si installé en .deb
sudo dpkg -r bandwicsh
```

---

## ⚙ Configuration requise

| Élément | Version |
|---|---|
| GNOME Shell | **42 ou supérieur** |
| Noyau Linux | avec `/proc/net/dev` (standard) |
| `fakeroot` + `dpkg-deb` | uniquement pour construire le `.deb` |

Aucune dépendance externe. Aucun daemon. Lecture directe depuis `/proc/net/dev` et `/sys/class/net/`.

---

## 🏗 Structure du projet

```
NetObserver-zaz/
├── extension/
│   ├── metadata.json       ← Identité de l'extension & versions GNOME cibles
│   ├── extension.js        ← Logique principale (GNOME Shell 42+ legacy style)
│   └── stylesheet.css      ← Style du widget panel
├── packaging/
│   ├── control.in          ← Template de contrôle Debian
│   └── postinst            ← Message post-installation
├── Makefile                ← Cibles : install / deb / tgz / clean / reload
├── install.sh              ← Installeur automatique
└── README.md
```

---

## � Fonctionnement

1. **Détection d'interface** — Lit `/proc/net/dev` et sélectionne la première interface non-loopback active (`eth0`, `wlp3s0`, `enp2s0`…).
2. **Compteurs d'octets** — Lit `/sys/class/net/<iface>/statistics/rx_bytes` et `tx_bytes` toutes les secondes.
3. **Conversion** — `(Δoctets × 8) ÷ 1 048 576 = Mb/s` (mégabits, pas mégaoctets).
4. **Auto-scaling** — Affichage automatique en `Kb/s`, `Mb/s` ou `Gb/s` selon la charge.

---

## 📜 Licence

[GPL-3.0](LICENSE) — libre d'utilisation, modification et redistribution.

---

<div align="center">
Made with ♥ by <strong>Achaire Zogo</strong>
</div>
