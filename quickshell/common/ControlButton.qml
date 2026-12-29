import QtQuick
import "../services"

// Border-free tonal quick-toggle button for the control center.
Item {
	id: root

	property string icon: ""
	property string label: ""
	property bool active: false
	property color activeColor: Colors.accent

	signal clicked()

	implicitHeight: 58

	Rectangle {
		anchors.fill: parent
		radius: 8
		color: root.active
			? Qt.alpha(root.activeColor, 0.16)
			: (mouse.containsMouse ? UiPrefs.surfaceHover : UiPrefs.surfaceRaised)

		Behavior on color {
			ColorAnimation {
				duration: UiPrefs.animDuration(110)
				easing.type: Easing.OutCubic
			}
		}
	}

	Column {
		anchors.centerIn: parent
		spacing: 3

		Text {
			anchors.horizontalCenter: parent.horizontalCenter
			text: root.icon
			color: root.active ? root.activeColor : Qt.alpha(Colors.foreground, 0.82)
			font.family: UiPrefs.iconFont
			font.pixelSize: 16
			font.weight: Font.DemiBold
		}

		Text {
			visible: root.label !== ""
			anchors.horizontalCenter: parent.horizontalCenter
			text: root.label
			color: root.active ? root.activeColor : Qt.alpha(Colors.foreground, 0.50)
			font.family: UiPrefs.font
			font.pixelSize: 10
			font.weight: Font.Medium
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
