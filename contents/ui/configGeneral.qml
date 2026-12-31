import QtQuick
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM

KCM.SimpleKCM {
    property alias cfg_tamanhoIcone: tamanho.value
    property alias cfg_indicador: indicador.currentIndex
    property alias cfg_celular: celular.checked
    property alias cfg_steam: steam.checked
    property alias cfg_epic: epic.checked
    property alias cfg_gog: gog.checked
    property alias cfg_outras: outras.checked
    property alias cfg_horas: horas.value
    property alias cfg_notificar: notificar.checked

    Kirigami.FormLayout {
        QQC2.SpinBox { id: tamanho; Kirigami.FormData.label: i18n("Icon size (%):"); from: 40; to: 100; stepSize: 5 }
        QQC2.ComboBox {
            id: indicador
            Kirigami.FormData.label: i18n("Indicator on icon:")
            model: [i18n("Number"), i18n("Dot"), i18n("None")]
        }
        QQC2.CheckBox { id: steam; Kirigami.FormData.label: i18n("Stores:"); text: "Steam" }
        QQC2.CheckBox { id: epic; text: "Epic Games" }
        QQC2.CheckBox { id: gog; text: "GOG" }
        QQC2.CheckBox { id: outras; text: i18n("Others (itch.io, Ubisoft, etc.)") }
        QQC2.CheckBox { id: celular; Kirigami.FormData.label: i18n("Mobile:"); text: i18n("Show mobile games") }
        QQC2.SpinBox { id: horas; Kirigami.FormData.label: i18n("Refresh every (hours):"); from: 1; to: 24 }
        QQC2.CheckBox { id: notificar; Kirigami.FormData.label: i18n("Alerts:"); text: i18n("Notify me about new games") }
    }
}
