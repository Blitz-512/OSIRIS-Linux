import Clutter from 'gi://Clutter';
import Gio from 'gi://Gio';
import GLib from 'gi://GLib';
import St from 'gi://St';
import * as Main from 'resource:///org/gnome/shell/ui/main.js';
import * as PanelMenu from 'resource:///org/gnome/shell/ui/panelMenu.js';
import * as PopupMenu from 'resource:///org/gnome/shell/ui/popupMenu.js';
import * as SystemActions from 'resource:///org/gnome/shell/misc/systemActions.js';
import * as Util from 'resource:///org/gnome/shell/misc/util.js';
import {Extension} from 'resource:///org/gnome/shell/extensions/extension.js';

const TERMINAL = 'org.gnome.Ptyxis.desktop';
const JELLY = 'compiz-windows-effect@hermes83.github.com';

export default class OsirisExtension extends Extension {
    enable() {
        // OSIRIS menu at the left of the top bar (the Super key still opens the overview)
        this._menu = new PanelMenu.Button(0.0, 'OSIRIS');
        this._menu.add_child(new St.Icon({
            gicon: Gio.icon_new_for_string(`${this.path}/osiris-symbolic.svg`),
            style_class: 'system-status-icon osiris-logo',
        }));
        // No side padding, so the highlight is as wide as it is tall
        this._menu.style = '-natural-hpadding: 0px; -minimum-hpadding: 0px; border-width: 0; border-radius: 99px;';
        this._menu.add_style_class_name('osiris-button');
        this._menu.set_size(28, 28);
        this._menu.y_expand = false;
        this._menu.y_align = Clutter.ActorAlign.CENTER;
        this._menu.menu.actor.add_style_class_name('osiris-menu');
        const actions = SystemActions.getDefault();
        const add = (text, icon, run) => {
            const item = new PopupMenu.PopupImageMenuItem(text, icon);
            item.connect('activate', run);
            this._menu.menu.addMenuItem(item);
        };
        const line = () => this._menu.menu.addMenuItem(new PopupMenu.PopupSeparatorMenuItem());

        // Wobbly "jelly" windows, off unless switched on here
        const shell = new Gio.Settings({schema_id: 'org.gnome.shell'});
        const jelly = new PopupMenu.PopupSwitchMenuItem('Jelly Windows',
            shell.get_strv('enabled-extensions').includes(JELLY));
        jelly.connect('toggled', (_item, on) => {
            const others = shell.get_strv('enabled-extensions').filter(id => id !== JELLY);
            shell.set_strv('enabled-extensions', on ? [...others, JELLY] : others);
        });

        add('About This Computer', 'computer-symbolic',
            () => Util.spawn(['gnome-control-center', 'system', 'about']));
        line();
        add('Configurator', 'emblem-system-symbolic', () => Util.spawn(['gnome-control-center']));
        add('Software', 'system-software-install-symbolic', () => Util.spawn(['gnome-software']));
        this._menu.menu.addMenuItem(jelly);
        line();
        add('Sleep', 'weather-clear-night-symbolic', () => actions.activateSuspend());
        add('Restart…', 'system-reboot-symbolic', () => actions.activateRestart());
        add('Shut Down…', 'system-shutdown-symbolic', () => actions.activatePowerOff());
        line();
        add('Lock Screen', 'system-lock-screen-symbolic', () => actions.activateLockScreen());
        add('Log Out…', 'system-log-out-symbolic', () => actions.activateLogout());

        Main.panel.addToStatusArea('osiris-menu', this._menu, 0, 'left');
        this._menu.container.style = 'padding-left: 8px;';
        this._menu.menu.connect('open-state-changed', (menu, open) => {
            if (!open)
                return;
            this._later('_alignId', () => {
                const [buttonX] = this._menu.get_transformed_position();
                const [menuX] = menu.box.get_transformed_position();
                const restingX = menuX - menu.box.translation_x;
                menu.box.translation_x = Math.round(buttonX - restingX);
            });
        });
        Main.panel.statusArea.activities.container.hide();

        this._hidden = new Map();
        this._tries = 0;
        this._trimQuickSettings();

        // The desktop pops in after logging in
        if (Main.layoutManager._startingUp) {
            this._startupId = Main.layoutManager.connect('startup-complete', () => {
                const ui = Main.layoutManager.uiGroup;
                ui.set_pivot_point(0.5, 0.5);
                ui.set({scale_x: 1.06, scale_y: 1.06, opacity: 0});
                ui.ease({
                    scale_x: 1, scale_y: 1, opacity: 255,
                    duration: 450,
                    mode: Clutter.AnimationMode.EASE_OUT_CUBIC,
                });
            });
        }

        // Terminal always stays pinned, first after the Deck
        this._shell = new Gio.Settings({schema_id: 'org.gnome.shell'});
        const pin = () => {
            const apps = this._shell.get_strv('favorite-apps');
            if (apps[0] !== TERMINAL)
                this._shell.set_strv('favorite-apps', [TERMINAL, ...apps.filter(a => a !== TERMINAL)]);
        };
        this._pinId = this._shell.connect('changed::favorite-apps', pin);
        pin();

        this._hooks = new Map();
        this._monitorsId = Main.layoutManager.connect('monitors-changed', () => this._brandDock());
        // And again whenever a new dock is created
        this._dockId = Main.layoutManager.uiGroup.connect('child-added', (_group, child) => {
            this._brandDeck(child);
            this._later('_brandId', () => this._brandDock());
        });
        this._brandDock();
    }

    // Power, lock and settings already live in the OSIRIS menu
    _trimQuickSettings() {
        const row = Main.panel.statusArea.quickSettings?._system?._systemItem?.child;
        if (!row) {
            // Quick Settings can load just after us
            if (++this._tries <= 10) {
                this._retryId = GLib.timeout_add_seconds(GLib.PRIORITY_DEFAULT, 1, () => {
                    this._retryId = 0;
                    this._trimQuickSettings();
                    return GLib.SOURCE_REMOVE;
                });
            }
            return;
        }
        const unwanted = ['ShutdownItem', 'LockItem', 'SettingsItem'];
        for (const item of row.get_children().filter(c => unwanted.includes(c.constructor.name))) {
            item.hide();
            this._hidden.set(item, item.connect('notify::visible', i => i.visible && i.hide()));
        }
    }

    // Brand the dock straight away, so the default icon never gets drawn
    _brandDock() {
        this._brandDeck(global.stage);
    }

    // Run once, after the current layout pass
    _later(key, run) {
        if (this[key])
            GLib.source_remove(this[key]);
        this[key] = GLib.idle_add(GLib.PRIORITY_DEFAULT_IDLE, () => {
            this[key] = 0;
            run();
            return GLib.SOURCE_REMOVE;
        });
    }

    _placeDivider() {
        const dash = this._dash;
        if (!dash)
            return;
        const box = dash._box;
        const isTerminal = c => c.child?.app?.get_id() === TERMINAL;
        let items = box.get_children().filter(c => c !== dash._separator);
        const at = items.findIndex(isTerminal);
        if (at < 0 || at === items.length - 1)
            return;
        // The dock only draws a divider when unpinned apps are open, so make
        // one if needed. Storing it on the dock lets the dock manage it.
        if (!dash._separator) {
            dash._separator = new St.Widget({
                style_class: 'dash-separator',
                y_align: Clutter.ActorAlign.CENTER,
                height: dash.iconSize,
            });
            box.insert_child_at_index(dash._separator, at + 1);
        } else if (box.get_children().indexOf(dash._separator) !== at + 1) {
            box.set_child_at_index(dash._separator, at + 1);
        }
        // Same space on both sides, so the line sits midway
        dash._separator.style = 'width: 1px; margin-left: 10px; margin-right: 10px;';
    }

    _brandDeck(actor) {
        // The dock object: keep its divider right after Terminal
        if (actor._showAppsIcon && actor._box && actor !== this._dash) {
            this._dash?._box?.disconnectObject(this);
            this._dash = actor;
            const move = () => this._later('_dividerId', () => this._placeDivider());
            actor._box.connectObject('child-added', move, 'child-removed', move, this);
            actor.connect('destroy', () => (this._dash = null));
            move();
        }

        const button = actor._showAppsIcon;
        if (button?.icon && !this._hooks.has(button.toggleButton)) {
            const gicon = Gio.icon_new_for_string(`${this.path}/deck.png`);
            // Two stacked copies: the bright one fades in on hover
            let bright = null;
            button.icon.createIcon = size => {
                const box = new St.Widget({layout_manager: new Clutter.BinLayout()});
                box.add_child(new St.Icon({gicon, icon_size: size}));
                bright = new St.Icon({gicon, icon_size: size, opacity: 0});
                const effect = new Clutter.BrightnessContrastEffect();
                effect.set_brightness(0.25);
                bright.add_effect(effect);
                box.add_child(bright);
                return box;
            };
            button.icon.update();
            // The dock resets its tooltip now and then, so pin the name
            const setLabel = Object.getPrototypeOf(button).setLabelText;
            button.setLabelText = () => setLabel.call(button, 'Deck');
            button.setLabelText();
            button.translation_x = 2; // a little closer to Terminal

            // No hover tile: brighten only the four squares
            button.icon.style = 'background-color: transparent; box-shadow: none;';
            button.toggleButton.style = 'background-color: transparent; box-shadow: none;';
            const id = button.toggleButton.connect('notify::hover', b => bright?.ease({
                opacity: b.hover ? 255 : 0,
                duration: 200,
                mode: Clutter.AnimationMode.EASE_OUT_QUAD,
            }));
            this._hooks.set(button.toggleButton, id);
            button.toggleButton.connect('destroy', b => this._hooks?.delete(b));
        }
        actor.get_children().forEach(child => this._brandDeck(child));
    }

    disable() {
        Main.layoutManager.uiGroup.disconnect(this._dockId);
        if (this._retryId)
            GLib.source_remove(this._retryId);
        this._retryId = 0;
        this._hidden.forEach((id, item) => {
            item.disconnect(id);
            item.show();
        });
        this._hidden = null;
        for (const key of ['_alignId', '_dividerId', '_brandId']) {
            if (this[key])
                GLib.source_remove(this[key]);
            this[key] = 0;
        }
        this._dash?._box?.disconnectObject(this);
        this._dash = null;
        if (this._startupId)
            Main.layoutManager.disconnect(this._startupId);
        this._startupId = 0;
        this._shell.disconnect(this._pinId);
        this._shell = null;
        Main.layoutManager.disconnect(this._monitorsId);
        this._hooks?.forEach((id, b) => b.disconnect(id));
        this._hooks = null;
        this._menu?.destroy();
        this._menu = null;
        Main.panel.statusArea.activities.container.show();
    }
}
