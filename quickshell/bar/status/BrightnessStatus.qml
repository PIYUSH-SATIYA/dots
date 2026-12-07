import QtQuick
import Quickshell
import "../../services"
import ".."

BarSliderDrawer {
	id: root

	function brightnessIcon(value) {
		if (value >= 75)
			return "󰃠"

		if (value >= 50)
			return "󰃟"

		if (value >= 25)
			return "󰃝"

		return "󰃞"
	}

	visible: Stats.brightnessAvailable
	iconText: root.brightnessIcon(Stats.brightness)
	iconColor: Colors.foreground
	value: Stats.brightness
	from: 0
	to: 100

	onWheeled: (delta) => Osd.adjustBrightness(delta > 0 ? "up" : "down", 2)
	onValueMoved: (value) => {
		Osd.setBrightness(value)
		Stats.brightness = Math.round(value)
	}
	onValueCommitted: (value) => {
		Osd.setBrightness(value)
		Stats.brightness = Math.round(value)
	}
}
