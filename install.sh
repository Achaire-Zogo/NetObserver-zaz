#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
#  Bandwicsh – Installer
# ─────────────────────────────────────────────────────────────────────────────
set -e

UUID="bandwicsh@zaz.gnome"
INSTALL_DIR="${HOME}/.local/share/gnome-shell/extensions/${UUID}"
BIN_DIR="${HOME}/.local/bin"
BIN_CMD="${BIN_DIR}/bandwicsh"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
EXT_DIR="${SCRIPT_DIR}/extension"

RED='\033[0;31m'; GREEN='\033[0;32m'; CYAN='\033[0;36m'; BOLD='\033[1m'; NC='\033[0m'

banner() {
  echo -e "${CYAN}${BOLD}"
  echo "  ██████╗  █████╗ ███╗   ██╗██████╗ ██╗    ██╗██╗ ██████╗███████╗██╗  ██╗"
  echo "  ██╔══██╗██╔══██╗████╗  ██║██╔══██╗██║    ██║██║██╔════╝██╔════╝██║  ██║"
  echo "  ██████╔╝███████║██╔██╗ ██║██║  ██║██║ █╗ ██║██║██║     ███████╗███████║"
  echo "  ██╔══██╗██╔══██║██║╚██╗██║██║  ██║██║███╗██║██║██║     ╚════██║██╔══██║"
  echo "  ██████╔╝██║  ██║██║ ╚████║██████╔╝╚███╔███╔╝██║╚██████╗███████║██║  ██║"
  echo "  ╚═════╝ ╚═╝  ╚═╝╚═╝  ╚═══╝╚═════╝  ╚══╝╚══╝ ╚═╝ ╚═════╝╚══════╝╚═╝  ╚═╝"
  echo -e "${NC}"
  echo -e "  ${BOLD}Real-time bandwidth monitor for GNOME Shell${NC}"
  echo ""
}

# ── Dependency check ──────────────────────────────────────────────────────────
check_deps() {
  if ! command -v gnome-shell &>/dev/null; then
    echo -e "${RED}✗ gnome-shell not found. Bandwicsh requires GNOME Shell 42+.${NC}"
    exit 1
  fi
  GNOME_VER=$(gnome-shell --version | grep -oP '\d+' | head -1)
  if [[ "${GNOME_VER}" -lt 42 ]]; then
    echo -e "${RED}✗ GNOME Shell ${GNOME_VER} detected. Version 42+ required.${NC}"
    exit 1
  fi
  echo -e "${GREEN}✓ GNOME Shell ${GNOME_VER} detected${NC}"
}

# ── Copy extension files ──────────────────────────────────────────────────────
do_install() {
  echo -e "${CYAN}→ Installing extension files...${NC}"
  mkdir -p "${INSTALL_DIR}"
  cp -r "${EXT_DIR}/"* "${INSTALL_DIR}/"
  echo -e "${GREEN}✓ Files copied to ${INSTALL_DIR}${NC}"
}

# ── Reload GNOME Shell so it picks up the new extension ──────────────────────
do_reload() {
  if [[ "${XDG_SESSION_TYPE}" == "x11" ]]; then
    echo -e "${CYAN}→ Reloading GNOME Shell (X11)...${NC}"
    if command -v dbus-send &>/dev/null; then
      dbus-send --session --type=method_call \
        --dest=org.gnome.Shell /org/gnome/Shell \
        org.gnome.Shell.Eval string:'global.reexec_self()' 2>/dev/null || true
      sleep 2
    fi
  else
    echo -e "${CYAN}  Wayland session detected – a re-login is needed to load new extensions.${NC}"
    echo -e "  Log out and back in, then run:  ${BOLD}bandwicsh enable${NC}"
    echo ""
  fi
}

# ── Enable the extension via gnome-extensions tool ───────────────────────────
do_enable() {
  echo -e "${CYAN}→ Enabling extension...${NC}"
  if command -v gnome-extensions &>/dev/null; then
    # Retry up to 5 s to let the shell finish reloading
    for i in 1 2 3 4 5; do
      if gnome-extensions enable "${UUID}" 2>/dev/null; then
        echo -e "${GREEN}✓ Extension enabled${NC}"
        return 0
      fi
      sleep 1
    done
    echo -e "  Could not auto-enable. Run manually:  ${BOLD}gnome-extensions enable ${UUID}${NC}"
  else
    echo -e "  Run:  ${BOLD}gnome-extensions enable ${UUID}${NC}"
  fi
}

# ── Install the global 'bandwicsh' command ────────────────────────────────────
do_install_cmd() {
  mkdir -p "${BIN_DIR}"
  cat > "${BIN_CMD}" <<'CMDEOF'
#!/bin/bash
UUID="bandwicsh@zaz.gnome"
INSTALL_DIR="${HOME}/.local/share/gnome-shell/extensions/${UUID}"
RED='\033[0;31m'; GREEN='\033[0;32m'; CYAN='\033[0;36m'; BOLD='\033[1m'; NC='\033[0m'

case "${1:-help}" in
  uninstall|remove)
    echo -e "${CYAN}→ Disabling extension...${NC}"
    gnome-extensions disable "${UUID}" 2>/dev/null || true
    echo -e "${CYAN}→ Removing files...${NC}"
    rm -rf "${INSTALL_DIR}"
    rm -f "${BASH_SOURCE[0]}"
    echo -e "${GREEN}✓ Bandwicsh completely removed.${NC}"
    ;;
  enable)
    gnome-extensions enable "${UUID}" 2>/dev/null && \
      echo -e "${GREEN}✓ Enabled${NC}" || \
      echo -e "${RED}✗ Could not enable – reload GNOME Shell first.${NC}"
    ;;
  disable)
    gnome-extensions disable "${UUID}" 2>/dev/null && \
      echo -e "${GREEN}✓ Disabled${NC}" || true
    ;;
  status)
    gnome-extensions show "${UUID}" 2>/dev/null || echo "Extension not found."
    ;;
  help|--help|-h|*)
    echo ""
    echo -e "  ${BOLD}bandwicsh${NC} — manage the Bandwicsh GNOME extension"
    echo ""
    echo "  Commands:"
    echo "    enable      Enable the extension"
    echo "    disable     Disable the extension"
    echo "    uninstall   Completely remove Bandwicsh from this system"
    echo "    status      Show extension status"
    echo ""
    ;;
esac
CMDEOF
  chmod +x "${BIN_CMD}"
  echo -e "${GREEN}✓ Global command installed: ${BOLD}bandwicsh${NC}"

  # Ensure ~/.local/bin is on PATH
  if [[ ":${PATH}:" != *":${BIN_DIR}:"* ]]; then
    # Add to shell config files for future sessions
    for RC in "${HOME}/.bashrc" "${HOME}/.bash_profile" "${HOME}/.profile"; do
      if [[ -f "${RC}" ]] && ! grep -q 'bandwicsh' "${RC}" 2>/dev/null; then
        echo "" >> "${RC}"
        echo "# Added by Bandwicsh installer" >> "${RC}"
        echo 'export PATH="${HOME}/.local/bin:${PATH}"' >> "${RC}"
      fi
    done
    # Export in the CURRENT session immediately
    export PATH="${BIN_DIR}:${PATH}"
    echo -e "  ${CYAN}~/.local/bin ajouté au PATH (session courante + futures sessions)${NC}"
  fi
}

# ── Uninstall (called via ./install.sh uninstall) ─────────────────────────────
do_uninstall() {
  echo -e "${CYAN}→ Disabling extension...${NC}"
  gnome-extensions disable "${UUID}" 2>/dev/null || true
  echo -e "${CYAN}→ Removing files from ${INSTALL_DIR}${NC}"
  rm -rf "${INSTALL_DIR}"
  echo -e "${CYAN}→ Removing global command...${NC}"
  rm -f "${BIN_CMD}"
  echo -e "${GREEN}✓ Bandwicsh completely removed.${NC}"
}

# ── Main ──────────────────────────────────────────────────────────────────────
banner

case "${1:-install}" in
  install)
    check_deps
    do_install
    do_install_cmd
    do_reload
    do_enable
    echo ""
    echo -e "${BOLD}  ✓ Bandwicsh is installed and active.${NC}"
    echo ""
    echo -e "  To uninstall from anywhere:  ${CYAN}bandwicsh uninstall${NC}"
    echo ""
    ;;
  uninstall)
    do_uninstall
    ;;
  *)
    echo "Usage: $0 [install|uninstall]"
    exit 1
    ;;
esac
