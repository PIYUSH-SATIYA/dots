import QtQuick
import "../services"

// Flat hairline quick-toggle cell for the control sidecar: no rounded pill box,
// just an icon + optional uppercase mono micro-label and a 2px bottom accent rail.
Item {
	id: root

	property string icon: ""
	property string label: ""
	property bool active: false
	property color activeColor: Colors.accent

	signal clicked()

	implicitHeight: 54

	Rectangle {
		anchors.fill: parent
		color: root.active
			? Qt.alpha(root.activeColor, 0.11)
			: (mouse.containsMouse ? Qt.alpha(Colors.foreground, 0.06) : "transparent")

		Behavior on color {
			ColorAnimation {
				duration: 120
				easing.type: Easing.OutCubic
			}
		}
	}

	Rectangle {
		anchors {
			left: parent.left
			right: parent.right
			bottom: parent.bottom
		}
		height: 2
		color: root.activeColor
		opacity: root.active ? 1 : 0

		Behavior on opacity {
			NumberAnimation {
				duration: 120
				easing.type: Easing.OutCubic
			}
		}
	}

	Column {
		anchors.centerIn: parent
		spacing: 4

		Text {
			anchors.horizontalCenter: parent.horizontalCenter
			text: root.icon
			color: root.active ? root.activeColor : Qt.alpha(Colors.foreground, 0.78)
			font.family: "CaskaydiaCove Nerd Font Propo"
			font.pixelSize: 17
			font.weight: Font.DemiBold
		}

		Text {
			visible: root.label !== ""
			anchors.horizontalCenter: parent.horizontalCenter
			text: root.label
			color: root.active ? root.activeColor : Qt.alpha(Colors.foreground, 0.44)
			font.family: "CaskaydiaCove Nerd Font Mono"
			font.pixelSize: 9
			font.weight: Font.DemiBold
			font.letterSpacing: 1.0
		}
	}

	MouseArea {
		id: mouse

		anchors.fill: parent
		cursorShape: Qt.PointingHandCursor
		hoverEnabled: true
		onClicked: root.clicked()
	}
}
