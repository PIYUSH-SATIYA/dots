import QtQuick
import Quickshell
import "../common"
import "../services"

Row {
	BarChunk {
		text: "󰂚"
		color: NotificationHub.dnd ? Colors.muted : Colors.accent
		fontSize: 14
		divider: false

		MouseArea {
			anchors.fill: parent
			cursorShape: Qt.PointingHandCursor
			onClicked: NotificationHub.toggleCenter()
		}

	}

	BarChunk {
		text: "QS"
		color: Colors.accent
		fontSize: 14
		divider: false
		horizontalPadding: 10

		MouseArea {
			anchors.fill: parent
			cursorShape: Qt.PointingHandCursor
			onClicked: LauncherHub.toggle()
		}

	}

}
