import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "../services"

Scope {
	PanelWindow {
		visible: Osd.visible
		anchors.bottom: true
		margins.bottom: 150
		implicitWidth: 252
		implicitHeight: 52
		exclusiveZone: 0
		focusable: false
		color: "transparent"
		WlrLayershell.namespace: "quickshell-osd"
		WlrLayershell.layer: WlrLayer.Overlay
		WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

		Rectangle {
			anchors.fill: parent
			radius: height / 2
			color: Qt.alpha(Colors.color0, 0.94)

			Row {
				anchors {
					left: parent.left
					right: parent.right
					verticalCenter: parent.verticalCenter
					leftMargin: 16
					rightMargin: 16
				}
				spacing: 12

				Text {
					width: 22
					height: 22
					text: Osd.icon
					color: Colors.foreground
					horizontalAlignment: Text.AlignHCenter
					verticalAlignment: Text.AlignVCenter
					font.family: "CaskaydiaCove Nerd Font Propo"
					font.pixelSize: 18
					font.weight: Font.DemiBold
				}

				Item {
					width: parent.width - 22 - 42 - 24
					height: 22

					Rectangle {
						anchors {
							left: parent.left
							right: parent.right
							verticalCenter: parent.verticalCenter
						}
						height: 5
						radius: 2.5
						color: Qt.alpha(Colors.foreground, 0.18)
					}

					Rectangle {
						anchors {
							left: parent.left
							verticalCenter: parent.verticalCenter
						}
						width: Math.max(0, Math.min(parent.width, parent.width * Osd.value))
						height: 5
						radius: 2.5
						color: Colors.foreground

						Behavior on width {
							NumberAnimation {
								duration: 130
								easing.type: Easing.OutCubic
							}
						}
					}
				}

				Text {
					width: 42
					height: 22
					text: Osd.text
					color: Colors.foreground
					horizontalAlignment: Text.AlignRight
					verticalAlignment: Text.AlignVCenter
					font.family: "CaskaydiaCove Nerd Font Propo"
					font.pixelSize: 12
					font.weight: Font.DemiBold
				}
			}
		}
	}

	IpcHandler {
		target: "osd"

		function volumeUp(step: int) {
			Osd.adjustVolume(Math.abs(Number(step)) || 5)
		}

		function volumeDown(step: int) {
			Osd.adjustVolume(-(Math.abs(Number(step)) || 5))
		}

		function toggleMute() {
			Osd.toggleMute()
		}

		function setVolume(step: int) {
			Osd.setVolume(step)
		}

		function brightnessUp(step: int) {
			Osd.adjustBrightness("up", Math.abs(Number(step)) || 5)
		}

		function brightnessDown(step: int) {
			Osd.adjustBrightness("down", Math.abs(Number(step)) || 5)
		}

		function setBrightness(step: int) {
			Osd.setBrightness(step)
		}
	}
}
