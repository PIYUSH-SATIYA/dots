import QtQuick
import "../services"

Rectangle {
	id: root

	property string label: ""
	property string value: ""
	property bool done: false
	property bool highlight: false

	implicitWidth: badgeRow.implicitWidth + 20
	implicitHeight: 26
	radius: 7
	color: root.highlight
		? Qt.alpha(Colors.warning, 0.18)
		: (root.done ? Qt.alpha(Colors.accent, 0.14) : Qt.alpha(Colors.foreground, 0.06))

	Row {
		id: badgeRow

		anchors.centerIn: parent
		spacing: 6

		Text {
			text: root.label
			color: root.highlight ? Colors.warning : Colors.muted
			font.family: "CaskaydiaCove Nerd Font Propo"
			font.pixelSize: 10
			font.weight: Font.DemiBold
			font.letterSpacing: 0.3
		}

		Text {
			text: root.value
			color: root.highlight
				? Colors.warning
				: (root.done ? Colors.accent : Colors.foreground)
			font.family: "CaskaydiaCove Nerd Font Propo"
			font.pixelSize: 11
			font.weight: Font.DemiBold
		}
	}
}
