import QtQuick
import Quickshell
import "../common"
import "../services"

Row {
	BarChunk {
		text: "󰂚"
		color: NotificationHub.dnd ? Colors.muted : Colors.accent
		fontSize: 16

		MouseArea {
			anchors.fill: parent
			cursorShape: Qt.PointingHandCursor
			onClicked: NotificationHub.toggleCenter()
		}

	}

	BarChunk {
		text: "󰀻"
		color: Colors.accent
		fontSize: 17
		horizontalPadding: 10

		MouseArea {
			anchors.fill: parent
			cursorShape: Qt.PointingHandCursor
			onClicked: LauncherHub.toggle()
		}

	}

}
