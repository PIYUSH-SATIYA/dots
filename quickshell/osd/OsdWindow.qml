import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "../services"

// Calm matte border-free OSD meter bar.
Scope {
	PanelWindow {
		visible: Osd.visible
		anchors.bottom: true
		margins.bottom: 120
		implicitWidth: 268
		implicitHeight: 44
		exclusiveZone: 0
		focusable: false
		color: "transparent"
		WlrLayershell.namespace: "quickshell-osd"
		WlrLayershell.layer: WlrLayer.Overlay
		WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

		Rectangle {
			anchors.fill: parent
			radius: 10
			color: UiPrefs.surface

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
					font.family: UiPrefs.iconFont
					font.pixelSize: 16
					font.weight: Font.DemiBold
				}

				Item {
					width: parent.width - 18 - 40 - 24
					height: 20

					Rectangle {
						anchors {
							left: parent.left
							right: parent.right
							verticalCenter: parent.verticalCenter
						}
						height: 3
						radius: 1.5
						color: Qt.alpha(Colors.foreground, 0.16)
					}

					Rectangle {
						anchors {
							left: parent.left
							verticalCenter: parent.verticalCenter
						}
						width: Math.max(0, Math.min(parent.width, parent.width * Osd.value))
						height: 3
						radius: 1.5
						color: Colors.accent

						Behavior on width {
							NumberAnimation {
								duration: UiPrefs.animDuration(110)
								easing.type: Easing.OutCubic
							}
						}
					}
				}

				Text {
					width: 40
					height: 20
					text: Osd.text
					color: Colors.foreground
					horizontalAlignment: Text.AlignRight
					verticalAlignment: Text.AlignVCenter
					font.family: UiPrefs.font
					font.pixelSize: 12
					font.weight: Font.Medium
				}
			}
		}
	}

	IpcHandler {
		target: "osd"

		function volumeUp(step: int) { Osd.adjustVolume(Math.abs(Number(step)) || 5) }
		function volumeDown(step: int) { Osd.adjustVolume(-(Math.abs(Number(step)) || 5)) }
		function toggleMute() { Osd.toggleMute() }
		function setVolume(step: int) { Osd.setVolume(step) }
		function brightnessUp(step: int) { Osd.adjustBrightness("up", Math.abs(Number(step)) || 5) }
		function brightnessDown(step: int) { Osd.adjustBrightness("down", Math.abs(Number(step)) || 5) }
		function setBrightness(step: int) { Osd.setBrightness(step) }
	}
}
