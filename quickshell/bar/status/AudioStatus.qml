import QtQuick
import Quickshell
import Quickshell.Services.Pipewire
import "../../services"
import ".."

BarSliderDrawer {
	id: root

	readonly property var sink: Pipewire.defaultAudioSink
	readonly property bool muted: Stats.muted
	readonly property int volume: Stats.volume

	function volumeIcon(value) {
		if (value <= 0)
			return "󰕿"

		if (value < 50)
			return "󰖀"

		return "󰕾"
	}

	visible: root.sink !== null
	iconText: root.muted ? "󰝟" : root.volumeIcon(root.volume)
	iconColor: root.muted ? Colors.muted : Colors.foreground
	value: root.volume
	from: 0
	to: 100

	onIconClicked: (button) => {
		if (button === Qt.LeftButton)
			Osd.toggleMute()
		else
			Quickshell.execDetached(["pavucontrol", "-t", "4"])
	}
	onWheeled: (delta) => Osd.adjustVolume(delta > 0 ? 2 : -2)
	onValueMoved: (value) => {
		Osd.setVolume(value)
		Stats.volume = Math.round(value)
	}
	onValueCommitted: (value) => {
		Osd.setVolume(value)
		Stats.volume = Math.round(value)
	}
}
