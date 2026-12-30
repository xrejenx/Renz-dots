import QtQuick

// M3 radio: one of a section, where a switch is on or off on its own. The ring
// and the dot grow under the finger, the way a switch's thumb does
Item {
    id: radio

    property bool checked
    property bool disabled

    signal toggled

    implicitWidth: Theme.dp(40)
    implicitHeight: Theme.dp(32)
    opacity: radio.disabled ? 0.38 : 1

    Rectangle {
        id: ring

        anchors.centerIn: parent
        readonly property real d: area.pressed ? Theme.dp(22) : Theme.dp(20)

        width: ring.d
        height: ring.d
        radius: height / 2
        color: "transparent"
        border.width: Theme.dp(2)
        border.color: radio.checked ? Theme.accent : Theme.outline

        Behavior on width {
            NumberAnimation {
                duration: Theme.durShort
                easing.type: Theme.easeStandard
            }
        }

        Behavior on height {
            NumberAnimation {
                duration: Theme.durShort
                easing.type: Theme.easeStandard
            }
        }

        Behavior on border.color {
            ColorAnimation {
                duration: Theme.durShort
            }
        }

        Rectangle {
            id: dot

            anchors.centerIn: parent
            readonly property real d: area.pressed ? Theme.dp(12) : Theme.dp(10)

            width: dot.d
            height: dot.d
            radius: height / 2
            color: Theme.accent
            scale: radio.checked ? 1 : 0
            visible: radio.checked

            Behavior on scale {
                NumberAnimation {
                    duration: Theme.durShort
                    easing.type: Theme.easeStandard
                }
            }

            Behavior on width {
                NumberAnimation {
                    duration: Theme.durShort
                    easing.type: Theme.easeStandard
                }
            }
        }
    }

    MouseArea {
        id: area

        anchors.fill: parent
        enabled: !radio.disabled
        cursorShape: Qt.PointingHandCursor
        onClicked: radio.toggled()
    }
}
