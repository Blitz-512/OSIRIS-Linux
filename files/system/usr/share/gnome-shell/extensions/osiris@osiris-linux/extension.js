import Gio from 'gi://Gio';
import GLib from 'gi://GLib';
import St from 'gi://St';
import * as Main from 'resource:///org/gnome/shell/ui/main.js';
import {Extension} from 'resource:///org/gnome/shell/extensions/extension.js';

export default class OsirisExtension extends Extension {
    enable() {
        // Top bar: swap the workspace dots for the OSIRIS mark
        this._button = Main.panel.statusArea.activities;
        this._original = this._button.get_first_child();
        if (this._original)
            this._button.remove_child(this._original);
        this._logo = new St.Icon({
            gicon: Gio.icon_new_for_string(`${this.path}/osiris-symbolic.svg`),
            style_class: 'system-status-icon',
        });
        this._button.add_child(this._logo);

        // The dock may load after us, so keep trying for a few seconds
        let tries = 0;
        this._timer = GLib.timeout_add_seconds(GLib.PRIORITY_DEFAULT, 1, () => {
            this._brandDeck(global.stage);
            if (++tries < 10)
                return GLib.SOURCE_CONTINUE;
            this._timer = 0;
            return GLib.SOURCE_REMOVE;
        });
    }

    _brandDeck(actor) {
        const button = actor._showAppsIcon;
        if (button?.icon) {
            const gicon = Gio.icon_new_for_string(`${this.path}/deck.png`);
            button.icon.createIcon = size => new St.Icon({gicon, icon_size: size});
            button.icon.update();
            button.setLabelText('Deck');
        }
        actor.get_children().forEach(child => this._brandDeck(child));
    }

    disable() {
        if (this._timer)
            GLib.source_remove(this._timer);
        this._timer = 0;
        this._logo?.destroy();
        if (this._original)
            this._button.add_child(this._original);
        this._logo = this._original = this._button = null;
    }
}
