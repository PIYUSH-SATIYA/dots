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
			clockDisplay.cycleMode()
		}

		function toggleLife() {
			LifeHub.toggleDrawer()
		}

		function openLife() {
			LifeHub.openDrawer()
		}

		function closeLife() {
			LifeHub.closeDrawer()
		}
	}

	anchors {
		top: true
		left: true
		right: true
	}

	Rectangle {
		anchors.fill: parent
		// While the Life drawer is open the bar deepens to the drawer's glass
		// tint, so the card reads as the bar itself extending downward.
		color: LifeHub.drawerOpen ? Colors.lifeGlass : Colors.barGlass

		Behavior on color {
			ColorAnimation {
				duration: 320
				easing.type: Easing.OutCubic
			}
		}

		// Soft sheen at the top edge; the bottom stays flat glass so the Life
		// drawer can join it without a visible seam.
		Rectangle {
			anchors {
				left: parent.left
				right: parent.right
				top: parent.top
			}
			height: 14
			gradient: Gradient {
				GradientStop { position: 0.0; color: Qt.alpha(Colors.foreground, 0.05) }
				GradientStop { position: 1.0; color: "transparent" }
			}
		}

		// Hairline disappears while the drawer is welded to the bar.
		Rectangle {
			anchors {
				left: parent.left
				right: parent.right
				bottom: parent.bottom
			}
			height: 1
			color: Qt.alpha(Colors.foreground, 0.07)
			opacity: LifeHub.drawerOpen ? 0 : 1

			Behavior on opacity {
				NumberAnimation {
					duration: 220
					easing.type: Easing.OutCubic
				}
			}
		}

		Row {
			anchors {
				left: parent.left
				leftMargin: 6
				verticalCenter: parent.verticalCenter
			}

			WorkspaceSwitcher {}
			MediaPlayer {}
		}

		ClockDisplay {
			id: clockDisplay

			anchors.centerIn: parent
		}

		Row {
			anchors {
				right: parent.right
				rightMargin: 6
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
