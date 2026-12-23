import QtQuick
import QtQuick.Layouts
import Caelestia.Config
import Caelestia.I18n
import Caelestia.Scheme
import qs.components
import qs.components.controls
import qs.components.filedialog
import qs.utils
import qs.modules.nexus.common

ColumnLayout {
    spacing: Tokens.spacing.extraSmall / 2

    SectionHeader {
        text: Tr.tr("Music")
    }

    ConnectedRect {
        first: true
        last: true
        Layout.fillWidth: true
        implicitHeight: folderRow.implicitHeight + Tokens.padding.medium * 2

        RowLayout {
            id: folderRow

            anchors.fill: parent
            anchors.margins: Tokens.padding.medium
            anchors.leftMargin: Tokens.padding.largeIncreased
            anchors.rightMargin: Tokens.padding.medium
            spacing: Tokens.spacing.medium

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2

                StyledText {
                    Layout.fillWidth: true
                    text: Tr.tr("Music folder")
                    font: Tokens.font.body.small
                }

                StyledText {
                    Layout.fillWidth: true
                    text: Tr.tr("Folder the player reads tracks from")
                    color: Colours.palette.outline
                    font: Tokens.font.label.small
                    elide: Text.ElideRight
                }

                StyledText {
                    Layout.fillWidth: true
                    text: Paths.shortenHome(Paths.musicdir)
                    color: Colours.palette.outline
                    font: Tokens.font.label.small
                    elide: Text.ElideMiddle
                }
            }

            IconButton {
                icon: "folder_open"
                type: IconButton.Tonal
                onClicked: folderDialog.open()
            }

            IconButton {
                visible: GlobalConfig.paths.musicDir !== GlobalConfig.paths.descriptorFor("musicDir").defaultValue
                icon: "restart_alt"
                type: IconButton.Tonal
                onClicked: GlobalConfig.paths.resetOption("musicDir")
            }
        }

        FileDialog {
            id: folderDialog

            initialDir: (Paths.musicdir || Paths.home).replace(/\/+$/, "").split("/")
            title: Tr.tr("Select the music folder")
            folderMode: true
            onAccepted: path => GlobalConfig.paths.musicDir = path
        }
    }
}
