import QtQuick
import "../services"

Rectangle {
	id: root

	property string label: ""
	property string value: ""
	property bool done: false
	property bool highlight: false

	implicitWidth: badgeRow.implicitWidth + 26
	implicitHeight: 34
	radius: 9
	color: root.highlight
		? Qt.alpha(Colors.warning, 0.20)
		: (root.done ? Qt.alpha(Colors.accent, 0.16) : Qt.alpha(Colors.foreground, 0.07))
	border.width: 1
	border.color: root.highlight
		? Qt.alpha(Colors.warning, 0.36)
		: (root.done ? Qt.alpha(Colors.accent, 0.30) : Qt.alpha(Colors.foreground, 0.08))

	Row {
		id: badgeRow

		anchors.centerIn: parent
		spacing: 8

		Text {
			text: root.label
			color: root.highlight ? Colors.warning : Colors.muted
			font.family: "CaskaydiaCove Nerd Font Propo"
			font.pixelSize: 12
			font.weight: Font.DemiBold
			font.letterSpacing: 0.4
		}

		Text {
			text: root.value
			color: root.highlight
				? Colors.warning
				: (root.done ? Colors.accent : Colors.foreground)
			font.family: "CaskaydiaCove Nerd Font Propo"
			font.pixelSize: 14
			font.weight: Font.DemiBold
		}
	}
}
