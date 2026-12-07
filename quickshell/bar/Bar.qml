import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "../services"
import "status"

PanelWindow {
	id: bar

	implicitHeight: 28
	exclusiveZone: 28
	color: "transparent"
	WlrLayershell.namespace: "quickshell-bar"

	IpcHandler {
		target: "bar"

		function toggle() {
			bar.visible = !bar.visible
		}

		function showBar() {
			bar.visible = true
		}

		function hideBar() {
			bar.visible = false
		}

		function toggleClock() {
			clockDisplay.alternate = !clockDisplay.alternate
		}
	}

	anchors {
		top: true
		left: true
		right: true
	}

	Rectangle {
		anchors.fill: parent
		color: Qt.alpha(Colors.color0, 0.4)

		Row {
			anchors {
				left: parent.left
				verticalCenter: parent.verticalCenter
			}

			WorkspaceSwitcher {}

			Rectangle {
				anchors.verticalCenter: parent.verticalCenter

				width: 1
				height: 14
				color: Colors.separator
			}

			MediaPlayer {}
		}

		ClockDisplay {
			id: clockDisplay

			anchors.centerIn: parent
		}

		Row {
			anchors {
				right: parent.right
				verticalCenter: parent.verticalCenter
			}

			SystemMetrics {}
			BatteryStatus {}
			PowerProfileStatus {}
			BluetoothStatus {}
			AudioStatus {}
			BrightnessStatus {}
			NetworkStatus {}
			TrayArea {
				window: bar
			}
			BarActions {}
		}
	}
}
