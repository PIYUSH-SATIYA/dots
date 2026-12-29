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

	IpcHandler {
		target: "ui"

		function toggleAnimations() {
			UiPrefs.toggleAnimations()
		}

		function cycleAnimations() {
			UiPrefs.cycleAnimationMode()
		}

		function setAnimations(mode: string) {
			UiPrefs.setAnimationMode(mode)
		}

		function status(): string {
			return JSON.stringify({
				animationMode: UiPrefs.animationMode,
				powerSaver: UiPrefs.powerSaver,
				animationsEnabled: UiPrefs.animationsEnabled,
			})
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
		color: LifeHub.drawerOpen ? UiPrefs.barSurfaceOpen : UiPrefs.barSurface

		Behavior on color {
			ColorAnimation {
				duration: UiPrefs.animDuration(240)
				easing.type: Easing.OutCubic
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
