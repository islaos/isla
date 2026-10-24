// The NixOS glance: a live glance only while a switch runs, its phase and build counts in the pill, a bubble and the card; "Switch failed" until dismissed.
import QtQuick
import qs.glances.kit
import qs.services.nixos
import qs.services.state
import "words.js" as Words

// Live (rank 5, under a running timer) while NixSwitch shows: the switch
// runs, ended well less than 4 s ago, or failed (or switched with some
// services failed) and was not dismissed; that lights its pager dot. Not a static glance: it is never in
// IslaState.glanceNames, so edit mode never lists it.
GlanceDef {
    name: "nixos"
    label: "NixOS"
    glyph: Theme.glyph.nix
    available: NixSwitch.shown
    liveRank: NixSwitch.shown ? 5 : 0
    attention: NixSwitch.needsDismiss
    row: Component {
        NixosRow {}
    }
    mini: Component {
        NixosMini {}
    }
    card: Component {
        NixosCard {}
    }

    function menuHead(entry) {
        return {
            glyph: Theme.glyph.nix,
            text: "NixOS ",
            bold: Words.title(NixSwitch)
        };
    }

    function actions(entry) {
        if (!NixSwitch.needsDismiss)
            return [];
        return [
            {
                label: "Dismiss",
                glyph: Theme.glyph.close,
                run: () => NixSwitch.dismiss()
            }
        ];
    }
}
