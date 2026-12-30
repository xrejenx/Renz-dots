import QtQuick
import QtQuick.Layouts
import Caelestia.Config
import Caelestia.I18n
import qs.components
import qs.services
import qs.modules.nexus.common

// The snow plugin's settings (see Snow.qml)
ColumnLayout {
    spacing: Tokens.spacing.extraSmall / 2

    SectionHeader {
        text: Tr.tr("Snowfall")
    }

    StepperRow {
        first: true
        label: Tr.tr("Amount")
        subtext: Tr.tr("How many flakes are in the air at once on each screen")
        value: SnowSettings.values.amount
        from: 20
        to: 600
        stepSize: 10
        onMoved: v => SnowSettings.values.amount = Math.round(v)
    }

    StepperRow {
        label: Tr.tr("Fall speed")
        subtext: Tr.tr("How fast the flakes fall, as a multiple of the usual")
        value: SnowSettings.values.speed
        from: 0.2
        to: 3
        stepSize: 0.1
        onMoved: v => SnowSettings.values.speed = v
    }

    StepperRow {
        last: true
        label: Tr.tr("Wind")
        subtext: Tr.tr("Pushes the snow sideways: below 0 to the left, above 0 to the right")
        value: SnowSettings.values.wind
        from: -1
        to: 1
        stepSize: 0.1
        onMoved: v => SnowSettings.values.wind = v
    }

    SectionHeader {
        text: Tr.tr("Where it settles")
    }

    ToggleRow {
        first: true
        text: Tr.tr("On widgets")
        subtext: Tr.tr("Builds up on top of the desktop widgets")
        checked: SnowSettings.values.settle
        onToggled: SnowSettings.values.settle = checked
    }

    ToggleRow {
        text: Tr.tr("Along the bottom")
        subtext: Tr.tr("Piles up slowly along the bottom edge of the screen")
        checked: SnowSettings.values.ground
        onToggled: SnowSettings.values.ground = checked
    }

    ToggleRow {
        text: Tr.tr("Fall in front of windows")
        subtext: Tr.tr("Snow falls over everything rather than only behind your windows")
        checked: SnowSettings.values.inFront
        onToggled: SnowSettings.values.inFront = checked
    }

    ToggleRow {
        last: true
        text: Tr.tr("Smooth")
        subtext: Tr.tr("Moves at your screen's full refresh rate, for recording. Uses a lot more power")
        checked: SnowSettings.values.smooth
        onToggled: SnowSettings.values.smooth = checked
    }
}
