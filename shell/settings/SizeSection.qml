// The settings card's Tamanho group: the interface size, the text size on top of it, and how large notifications open.
import QtQuick
import qs.services.state

// Each choice applies at once to every island (IslaState.setIslandPref);
// Theme turns them into its `ui`, `text` and `notice` factors.
SettingsCard {
    id: section

    function percent(values) {
        return values.map(v => [v, Math.round(v * 100) + "%"]);
    }

    SettingRow {
        stacked: true
        title: "Tamanho da interface"
        sub: "A ilha inteira. Super+Alt+= e Super+Alt+- mudam, Super+Alt+0 volta a 100%"

        Segmented {
            label: "Tamanho da interface"
            options: section.percent(IslaState.uiScales)
            current: IslaState.uiScale
            onPicked: value => IslaState.setIslandPref("uiScale", value)
        }
    }
    SettingRow {
        stacked: true
        title: "Tamanho do texto"
        sub: "Por cima do tamanho da interface"

        Segmented {
            label: "Tamanho do texto"
            options: section.percent([0.9, 1, 1.15, 1.3, 1.5])
            current: IslaState.textScale
            onPicked: value => IslaState.setIslandPref("textScale", value)
        }
    }
    SettingRow {
        title: "Notificações"
        sub: "O quanto chegam maiores que o resto"

        Segmented {
            label: "Notificações"
            options: [[1, "Normal"], [1.2, "Maior"], [1.4, "Grande"]]
            current: IslaState.noticeScale
            onPicked: value => IslaState.setIslandPref("noticeScale", value)
        }
    }
}
