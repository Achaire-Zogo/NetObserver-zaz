NAME      := bandwicsh@zaz.gnome
VERSION   := 1
DIST_DIR  := dist
EXT_DIR   := extension
INSTALL_DIR := $(HOME)/.local/share/gnome-shell/extensions/$(NAME)

DEB_NAME  := bandwicsh_$(VERSION)_all
TGZ_NAME  := bandwicsh_$(VERSION)

.PHONY: all install uninstall dist deb tgz clean reload

all: dist

# ── Install directly into local GNOME extensions ───────────────────────────
install:
	@echo "→ Installing $(NAME) ..."
	@mkdir -p "$(INSTALL_DIR)"
	@cp -r $(EXT_DIR)/* "$(INSTALL_DIR)/"
	@echo "✓ Installed to $(INSTALL_DIR)"
	@gnome-extensions enable $(NAME) 2>/dev/null && echo "✓ Extension enabled" || \
		echo "  Run: gnome-extensions enable $(NAME)  (after reloading GNOME Shell)"

uninstall:
	@echo "→ Removing $(NAME) ..."
	@rm -rf "$(INSTALL_DIR)"
	@echo "✓ Uninstalled."

# ── Enable / reload helpers ─────────────────────────────────────────────────
reload:
	@gnome-extensions disable $(NAME) 2>/dev/null || true
	@gnome-extensions enable  $(NAME)
	@echo "✓ Extension reloaded."

# ── Distribution packages ────────────────────────────────────────────────────
dist: deb tgz

deb: _deb_tree
	@echo "→ Building .deb ..."
	@fakeroot dpkg-deb --build $(DIST_DIR)/$(DEB_NAME) $(DIST_DIR)/$(DEB_NAME).deb
	@echo "✓ $(DIST_DIR)/$(DEB_NAME).deb"

tgz:
	@echo "→ Building .tar.gz ..."
	@mkdir -p $(DIST_DIR)
	@tar -czf $(DIST_DIR)/$(TGZ_NAME).tar.gz \
		-C . \
		--transform "s|^$(EXT_DIR)|$(TGZ_NAME)|g" \
		$(EXT_DIR)
	@echo "✓ $(DIST_DIR)/$(TGZ_NAME).tar.gz"

_deb_tree:
	@mkdir -p $(DIST_DIR)/$(DEB_NAME)/DEBIAN
	@mkdir -p "$(DIST_DIR)/$(DEB_NAME)/usr/share/gnome-shell/extensions/$(NAME)"
	@cp -r $(EXT_DIR)/* "$(DIST_DIR)/$(DEB_NAME)/usr/share/gnome-shell/extensions/$(NAME)/"
	@sed \
		-e "s/__VERSION__/$(VERSION)/g" \
		packaging/control.in \
		> $(DIST_DIR)/$(DEB_NAME)/DEBIAN/control
	@cp packaging/postinst $(DIST_DIR)/$(DEB_NAME)/DEBIAN/postinst
	@chmod 0755 $(DIST_DIR)/$(DEB_NAME)/DEBIAN/postinst

clean:
	@rm -rf $(DIST_DIR)
	@echo "✓ dist/ cleaned."
