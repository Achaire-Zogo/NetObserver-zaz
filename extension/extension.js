'use strict';

const { GLib, GObject, St, Clutter } = imports.gi;
const Main      = imports.ui.main;
const PanelMenu = imports.ui.panelMenu;
const PopupMenu = imports.ui.popupMenu;

const REFRESH_INTERVAL = 1; // seconds
const BYTES_PER_MB     = 1024 * 1024;

// ─── Indicator ───────────────────────────────────────────────────────────────

const BandwicshIndicator = GObject.registerClass(
class BandwicshIndicator extends PanelMenu.Button {

    _init() {
        super._init(0.0, 'Bandwicsh');

        // ── Layout ──
        this._box = new St.BoxLayout({
            style_class: 'bandwicsh-box',
            vertical: false,
            reactive: true,
        });
        this.add_child(this._box);

        // ── Bandwidth labels ──
        this._labelBox = new St.BoxLayout({
            style_class: 'bandwicsh-label-box',
            vertical: true,
        });
        this._box.add_child(this._labelBox);

        this._dlLabel = new St.Label({
            text: '\u2193 --.- Mb/s',
            style_class: 'bandwicsh-dl',
            y_align: Clutter.ActorAlign.CENTER,
        });
        this._ulLabel = new St.Label({
            text: '\u2191 --.- Mb/s',
            style_class: 'bandwicsh-ul',
            y_align: Clutter.ActorAlign.CENTER,
        });
        this._labelBox.add_child(this._dlLabel);
        this._labelBox.add_child(this._ulLabel);

        // ── Popup menu ──
        this._buildMenu();

        // ── State ──
        this._prevRx     = 0;
        this._prevTx     = 0;
        this._firstSample = false;
        this._iface      = null;
        this._peakDl     = 0;
        this._peakUl     = 0;

        // ── Detect interface once, then poll ──
        this._updateIface();

        // ── Polling ──
        this._timeout = GLib.timeout_add_seconds(GLib.PRIORITY_DEFAULT, REFRESH_INTERVAL, () => {
            this._refresh();
            return GLib.SOURCE_CONTINUE;
        });
    }

    // ── Menu ────────────────────────────────────────────────────────────────

    _buildMenu() {
        this._menuIface = new PopupMenu.PopupMenuItem('Interface: \u2014', { reactive: false });
        this._menuIface.label.style_class = 'bandwicsh-menu-info';
        this.menu.addMenuItem(this._menuIface);

        this._menuPeakDl = new PopupMenu.PopupMenuItem('Peak \u2193: \u2014 Mb/s', { reactive: false });
        this._menuPeakDl.label.style_class = 'bandwicsh-menu-info';
        this.menu.addMenuItem(this._menuPeakDl);

        this._menuPeakUl = new PopupMenu.PopupMenuItem('Peak \u2191: \u2014 Mb/s', { reactive: false });
        this._menuPeakUl.label.style_class = 'bandwicsh-menu-info';
        this.menu.addMenuItem(this._menuPeakUl);

        this.menu.addMenuItem(new PopupMenu.PopupSeparatorMenuItem());

        let resetItem = new PopupMenu.PopupMenuItem('Reset peaks');
        resetItem.connect('activate', () => {
            this._peakDl = 0;
            this._peakUl = 0;
            this._updateMenuPeaks();
        });
        this.menu.addMenuItem(resetItem);
    }

    _updateMenuPeaks() {
        this._menuPeakDl.label.set_text('Peak \u2193: ' + this._fmt(this._peakDl));
        this._menuPeakUl.label.set_text('Peak \u2191: ' + this._fmt(this._peakUl));
    }

    // ── Interface detection (reads /proc/net/dev, picks first non-loopback) ────

    _updateIface() {
        const newIface = this._detectIface();
        if (newIface !== this._iface) {
            this._firstSample = false;
        }
        this._iface = newIface;
        this._menuIface.label.set_text('Interface: ' + (this._iface || '—'));
    }

    _detectIface() {
        try {
            const [, bytes] = GLib.file_get_contents('/proc/net/dev');
            const lines = new TextDecoder('utf-8').decode(bytes).split('\n');
            for (let i = 2; i < lines.length; i++) {
                const line = lines[i].trim();
                if (!line) continue;
                const iface = line.split(':')[0].trim();
                if (iface && iface !== 'lo') return iface;
            }
        } catch (e) { /* fall through */ }
        return null;
    }

    // ── Bandwidth refresh ────────────────────────────────────────────────────

    _refresh() {
        this._updateIface();

        if (!this._iface) {
            this._dlLabel.set_text('\u2193 --.- Mb/s');
            this._ulLabel.set_text('\u2191 --.- Mb/s');
            return;
        }

        const stats = this._readNetStats(this._iface);
        if (!stats) return;

        const { rx, tx } = stats;

        if (!this._firstSample) {
            this._prevRx      = rx;
            this._prevTx      = tx;
            this._firstSample = true;
            return;
        }

        const dlBytes = (rx - this._prevRx) / REFRESH_INTERVAL;
        const ulBytes = (tx - this._prevTx) / REFRESH_INTERVAL;

        this._prevRx = rx;
        this._prevTx = tx;

        const dlMbps = (dlBytes * 8) / BYTES_PER_MB;
        const ulMbps = (ulBytes * 8) / BYTES_PER_MB;

        if (dlMbps > this._peakDl) this._peakDl = dlMbps;
        if (ulMbps > this._peakUl) this._peakUl = ulMbps;

        this._dlLabel.set_text('\u2193 ' + this._fmt(dlMbps));
        this._ulLabel.set_text('\u2191 ' + this._fmt(ulMbps));

        if (this.menu.isOpen) this._updateMenuPeaks();
    }

    _readNetStats(iface) {
        try {
            const rxPath = '/sys/class/net/' + iface + '/statistics/rx_bytes';
            const txPath = '/sys/class/net/' + iface + '/statistics/tx_bytes';
            const [, rxBytes] = GLib.file_get_contents(rxPath);
            const [, txBytes] = GLib.file_get_contents(txPath);
            const decoder = new TextDecoder('utf-8');
            const rx = parseInt(decoder.decode(rxBytes).trim(), 10);
            const tx = parseInt(decoder.decode(txBytes).trim(), 10);
            if (isNaN(rx) || isNaN(tx)) return null;
            return { rx, tx };
        } catch (e) {
            return null;
        }
    }

    _fmt(mbps) {
        if (mbps >= 1000) return (mbps / 1000).toFixed(2) + ' Gb/s';
        if (mbps >= 1)    return mbps.toFixed(2) + ' Mb/s';
        return (mbps * 1000).toFixed(1) + ' Kb/s';
    }

    // ── Cleanup ──────────────────────────────────────────────────────────────

    destroy() {
        if (this._timeout) {
            GLib.source_remove(this._timeout);
            this._timeout = null;
        }
        super.destroy();
    }
});

// ─── Entry points ─────────────────────────────────────────────────────────────

let _indicator = null;

function enable() {
    _indicator = new BandwicshIndicator();
    Main.panel.addToStatusArea('bandwicsh', _indicator, 0, 'right');
}

function disable() {
    if (_indicator) {
        _indicator.destroy();
        _indicator = null;
    }
}
