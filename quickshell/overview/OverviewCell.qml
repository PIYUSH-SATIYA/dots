import QtQuick
import "../services"

// Compact workspace thumbnail slot for the spatial overview dock.
Item {
	id: root

	property int workspaceId: 1
	property var windows: []
	property var cards: []
	property int total: 0
	property int monitorWidth: 1920
	property int monitorHeight: 1080
	property bool selected: false
	property bool current: false

	signal activated()
	signal windowActivated(string address)

	Rectangle {
		anchors.fill: parent
		radius: 10
		color: root.selected
			? UiPrefs.surfaceSelected
			: root.current
				? Qt.alpha(Colors.accent, 0.08)
				: (root.total > 0 ? Colors.color0 : Qt.alpha(Colors.color0, 0.42))
	}

	Rectangle {
		visible: root.selected || root.current
		anchors {
			bottom: parent.bottom
			horizontalCenter: parent.horizontalCenter
			bottomMargin: 6
		}
		width: root.selected ? 24 : 8
		height: 3
		radius: 1.5
		color: Colors.accent
	}

	// Tiny header row.
	Item {
		anchors {
			left: parent.left
			right: parent.right
			top: parent.top
			leftMargin: 10
			rightMargin: 10
			topMargin: 8
		}
		height: 18

		Text {
			anchors.left: parent.left
			anchors.verticalCenter: parent.verticalCenter
			text: root.workspaceId === 10 ? "0" : String(root.workspaceId)
			color: root.selected || root.current
				? Colors.accent
				: (root.total > 0 ? Colors.foreground : Qt.alpha(Colors.foreground, 0.34))
			font.family: UiPrefs.displayFont
			font.pixelSize: 13
			font.weight: Font.Bold
		}

		Text {
			visible: root.total > 0
			anchors.right: parent.right
			anchors.verticalCenter: parent.verticalCenter
			text: String(root.total)
			color: Qt.alpha(Colors.foreground, 0.44)
			font.family: UiPrefs.font
			font.pixelSize: 10
			font.weight: Font.Medium
		}
	}

	// Mini layout preview inside the dock slot.
	Rectangle {
		id: mini

		anchors {
			left: parent.left
			right: parent.right
			top: parent.top
			bottom: parent.bottom
			leftMargin: 10
			rightMargin: 10
			topMargin: 30
			bottomMargin: 16
		}
		radius: 5
		color: Qt.alpha(Colors.background, root.total > 0 ? 0.46 : 0.22)

		Repeater {
			model: root.windows

			delegate: Rectangle {
				required property var modelData

				x: modelData.x / root.monitorWidth * mini.width + 1
				y: modelData.y / root.monitorHeight * mini.height + 1
				width: Math.max(3, modelData.width / root.monitorWidth * mini.width - 2)
				height: Math.max(3, modelData.height / root.monitorHeight * mini.height - 2)
				radius: 2
				color: root.selected
					? Qt.alpha(Colors.accent, 0.55)
					: Qt.alpha(Colors.foreground, 0.22)
			}
		}
	}

	MouseArea {
		anchors.fill: parent
		hoverEnabled: true
		cursorShape: Qt.PointingHandCursor
		onEntered: OverviewHub.selected = root.workspaceId - 1
		onClicked: root.activated()
	}
}
