import QtQuick
import Quickshell
import "../../common"
import "../../services"
import ".."

BarChunk {
	id: root

	text: Stats.wifiConnected ? "󰤨 " + Stats.wifiSsid : "󰤭"
	color: Stats.wifiConnected ? Qt.alpha(Colors.foreground, 0.72) : Colors.muted

	MouseArea {
		anchors.fill: parent
		cursorShape: Qt.PointingHandCursor
		acceptedButtons: Qt.LeftButton | Qt.RightButton
		onClicked: (mouse) => {
			if (mouse.button === Qt.LeftButton)
				Quickshell.execDetached(["kitty", "--class", "floating_impala", "impala"])
			else
				Quickshell.execDetached(["iwctl", "station", "wlan0", "scan"])
		}
	}

}
