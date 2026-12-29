import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "../services"

// Sharp flat frosted OSD meter strip matching the editorial shell language.
Scope {
	PanelWindow {
		visible: Osd.visible
		anchors.bottom: true
		margins.bottom: 120
		implicitWidth: 280
		implicitHeight: 44
		exclusiveZone: 0
		focusable: false
		color: "transparent"
		WlrLayershell.namespace: "quickshell-osd"
		WlrLayershell.layer: WlrLayer.Overlay
		WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

		Rectangle {
			anchors.fill: parent
			radius: 0
			color: Qt.alpha(Colors.color0, 0.68)
			border.width: 1
			border.color: Qt.alpha(Colors.foreground, 0.16)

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
					width: 18
					height: 20
					text: Osd.icon
					color: Colors.accent
					horizontalAlignment: Text.AlignHCenter
					verticalAlignment: Text.AlignVCenter
					font.family: "CaskaydiaCove Nerd Font Propo"
					font.pixelSize: 16
					font.weight: Font.DemiBold
				}

				Item {
					width: parent.width - 18 - 44 - 24
					height: 20

					Rectangle {
						anchors {
							left: parent.left
							right: parent.right
							verticalCenter: parent.verticalCenter
						}
						height: 2
						color: Qt.alpha(Colors.foreground, 0.18)
					}

					Rectangle {
						anchors {
							left: parent.left
							verticalCenter: parent.verticalCenter
						}
						width: Math.max(0, Math.min(parent.width, parent.width * Osd.value))
						height: 2
						color: Colors.accent

						Behavior on width {
							NumberAnimation {
								duration: 120
								easing.type: Easing.OutCubic
							}
						}
					}
				}

				Text {
					width: 44
					height: 20
					text: Osd.text
					color: Colors.foreground
					horizontalAlignment: Text.AlignRight
					verticalAlignment: Text.AlignVCenter
					font.family: "CaskaydiaCove Nerd Font Mono"
					font.pixelSize: 11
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
