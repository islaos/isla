// The NixOS glance: a static glance where the island can start a switch (its card's Switch), a live one while a switch runs, its phase and build counts in the pill, a bubble and the card; "Switch failed" until dismissed.
import QtQuick
import qs.glances.kit
import qs.services.nixos
import qs.services.state
import "words.js" as Words

// Static (in IslaState.glanceNames, Home only until put in the pill)
// when modules.isla.nixos.switchCommand gives the island a command;
// without one it shows only while a terminal's switch does, as before.
// Live (rank 5, under a running timer) while NixSwitch shows: the switch
// runs, ended well less than 4 s ago, or failed (or switched with some
// services failed) and was not dismissed; that lights its pager dot.
// A switch starts only from the card, beside its last result: the quick
// actions hold Cancel switch while it builds and Dismiss after a failure.
GlanceDef {
    // i18n: not text
    name: "nixos"
    // i18n: not text
    label: "NixOS"
    glyph: Theme.glyph.nix
    available: NixSwitch.shown || SwitchRun.available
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
    sizes: ["S", "Wide"] // i18n: not text
    widget: Component {
        NixosWidget {}
    }

    function menuHead(entry) {
        return {
            glyph: Theme.glyph.nix,
            // i18n: not text
            text: "NixOS ",
            bold: Words.title(NixSwitch)
        };
    }

    function hubText(entry) {
        return NixSwitch.shown ? "" : Words.last(NixSwitch);
    }

    function actions(entry) {
        if (NixSwitch.cancellable)
            return [
                {
                    label: qsTrId("glances.nixosGlance.cancelSwitch"),
                    glyph: Theme.glyph.close,
                    run: () => NixSwitch.cancel()
                }
            ];
        if (!NixSwitch.needsDismiss)
            return [];
        return [
            {
                label: qsTrId("glances.nixosGlance.dismiss"),
                glyph: Theme.glyph.close,
                run: () => NixSwitch.dismiss()
            }
        ];
    }
}
