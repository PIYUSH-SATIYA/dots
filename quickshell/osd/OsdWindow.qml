import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "../services"

// Minimal vertical OSD meter docked to the right edge — never blocks bottom
// content, videos, or terminal prompts. Solid calm matte surface.
Scope {
	PanelWindow {
		visible: Osd.visible
		anchors.right: true
		margins.right: 20
		implicitWidth: 48
		implicitHeight: 184
		exclusiveZone: 0
		focusable: false
		color: "transparent"
		WlrLayershell.namespace: "quickshell-osd"
		WlrLayershell.layer: WlrLayer.Overlay
		WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

		Rectangle {
			anchors.fill: parent
			radius: UiPrefs.radiusSheet
			color: UiPrefs.surface

			Column {
				anchors {
					fill: parent
					topMargin: 12
					bottomMargin: 12
				}
				spacing: 10

				Text {
					anchors.horizontalCenter: parent.horizontalCenter
					text: Osd.text.replace("%", "")
					color: Colors.foreground
					font.family: UiPrefs.displayFont
					font.pixelSize: 12
					font.weight: Font.Bold
				}

				Item {
					anchors.horizontalCenter: parent.horizontalCenter
					width: 8
					height: parent.height - 16 - 18 - 20

					Rectangle {
						anchors.fill: parent
						radius: 4
						color: Qt.alpha(Colors.foreground, 0.14)
					}

					Rectangle {
						anchors {
							left: parent.left
							right: parent.right
							bottom: parent.bottom
						}
						height: Math.max(0, Math.min(parent.height, parent.height * Osd.value))
						radius: 4
						color: Colors.accent

						Behavior on height {
							NumberAnimation {
								duration: UiPrefs.animDuration(110)
								easing.type: Easing.OutCubic
							}
						}
					}
				}

				Text {
					anchors.horizontalCenter: parent.horizontalCenter
					text: Osd.icon
					color: Colors.accent
					font.family: UiPrefs.iconFont
					font.pixelSize: 16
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
