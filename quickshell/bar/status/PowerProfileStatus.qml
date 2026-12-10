import QtQuick
import Quickshell.Services.UPower
import "../../common"
import "../../services"
import ".."

BarChunk {
	id: root

	readonly property int profile: PowerProfiles.profile

	text: root.profile === PowerProfile.Performance ? "󰓅" : (root.profile === PowerProfile.PowerSaver ? "󰌪" : "󰾅")
	color: root.profile === PowerProfile.Performance ? Colors.accent : (root.profile === PowerProfile.PowerSaver ? Colors.muted : Qt.alpha(Colors.foreground, 0.72))

	MouseArea {
		anchors.fill: parent
		cursorShape: Qt.PointingHandCursor
		onClicked: PowerProfiles.profile = (PowerProfiles.profile + 1) % 3
	}

}
