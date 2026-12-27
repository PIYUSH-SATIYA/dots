import QtQuick
import "../services"

Rectangle {
	id: root

	property string label: ""
	property string value: ""
	property string symbol: ""
	property bool done: false
	property bool highlight: false

	readonly property color tone: root.highlight ? Colors.warning : Colors.accent
	readonly property bool active: root.highlight || root.done

	implicitWidth: 150
	implicitHeight: 50
	radius: 12
	color: root.highlight
		? Qt.alpha(Colors.warning, 0.12)
		: (root.done ? Qt.alpha(Colors.accent, 0.10) : Qt.alpha(Colors.foreground, 0.045))
	border.width: 1
	border.color: root.highlight
		? Qt.alpha(Colors.warning, 0.32)
		: (root.done ? Qt.alpha(Colors.accent, 0.22) : Qt.alpha(Colors.foreground, 0.08))

	Behavior on color {
		ColorAnimation {
			duration: 180
			easing.type: Easing.OutCubic
		}
	}

	Row {
		anchors {
			left: parent.left
			leftMargin: 12
			verticalCenter: parent.verticalCenter
		}
		spacing: 10

		Rectangle {
			width: 24
			height: 24
			radius: 12
			anchors.verticalCenter: parent.verticalCenter
			color: root.highlight
				? Qt.alpha(Colors.warning, 0.18)
				: (root.done ? Qt.alpha(Colors.accent, 0.18) : Qt.alpha(Colors.foreground, 0.06))
			border.width: 1
			border.color: root.highlight
				? Qt.alpha(Colors.warning, 0.36)
				: (root.done ? Qt.alpha(Colors.accent, 0.34) : Qt.alpha(Colors.foreground, 0.10))

			Text {
				anchors.centerIn: parent
				text: root.symbol.length > 0 ? root.symbol : (root.done ? "✓" : "•")
				color: root.highlight
					? Colors.warning
					: (root.done ? Colors.accent : Colors.muted)
				font.family: "CaskaydiaCove Nerd Font Propo"
				font.pixelSize: 12
				font.weight: Font.Bold
			}
		}

		Column {
			anchors.verticalCenter: parent.verticalCenter
			spacing: 0

			Text {
				text: root.label.toUpperCase()
				color: root.highlight
					? Qt.alpha(Colors.warning, 0.88)
					: Qt.alpha(Colors.foreground, 0.50)
				font.family: "CaskaydiaCove Nerd Font Propo"
				font.pixelSize: 10
				font.weight: Font.DemiBold
				font.letterSpacing: 0.9
			}

			Text {
				text: root.value
				color: root.highlight
					? Colors.warning
					: (root.done ? Colors.foreground : Qt.alpha(Colors.foreground, 0.82))
				font.family: "CaskaydiaCove Nerd Font Propo"
				font.pixelSize: 13
				font.weight: Font.DemiBold
			}
		}
	}
}
