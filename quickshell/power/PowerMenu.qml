import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "../services"

// Compact centered power panel — calm matte surface, Inter typography, zero
// border boxes or divider lines, GPU-only Translate+opacity animation.
Scope {
	id: root

	property bool opened: false
	property int selectedIndex: 0
	property real reveal: 0

	readonly property var actions: [
		{ key: "1", label: "Lock", detail: "Screen", command: ["hyprlock"] },
		{ key: "2", label: "Suspend", detail: "Sleep", command: ["sh", "-c", "pidof hyprlock >/dev/null || (hyprlock &); sleep 1; systemctl suspend"] },
		{ key: "3", label: "Logout", detail: "Session", command: ["sh", "-c", "hyprctl dispatch 'hl.dsp.exit()'"] },
		{ key: "4", label: "Reboot", detail: "Restart", command: ["systemctl", "reboot"] },
		{ key: "5", label: "Power off", detail: "Shut down", destructive: true, command: ["systemctl", "poweroff"] }
	]

	function show() {
		root.selectedIndex = 0
		root.opened = true
	}

	function close() {
		root.opened = false
	}

	function toggle() {
		if (root.opened)
			root.close()
		else
			root.show()
	}

	function move(step) {
		root.selectedIndex = (root.selectedIndex + step + root.actions.length) % root.actions.length
	}

	function runIndex(index) {
		if (index < 0 || index >= root.actions.length)
			return
		root.run(root.actions[index].command)
	}

	function runSelected() {
		root.runIndex(root.selectedIndex)
	}

	function run(command) {
		root.close()
		Quickshell.execDetached(command)
	}

	NumberAnimation {
		id: revealAnim

		target: root
		property: "reveal"
		easing.type: Easing.OutCubic
	}

	onOpenedChanged: {
		revealAnim.stop()
		const dur = UiPrefs.animDuration(root.opened ? 200 : 130)
		if (dur === 0) {
			root.reveal = root.opened ? 1 : 0
			return
		}
		revealAnim.from = root.reveal
		revealAnim.to = root.opened ? 1 : 0
		revealAnim.duration = dur
		revealAnim.start()
	}

	IpcHandler {
		target: "power"

		function toggle() { root.toggle() }
		function open() { root.show() }
		function close() { root.close() }
	}

	PanelWindow {
		id: window

		visible: root.opened || root.reveal > 0
		anchors {
			top: true
			bottom: true
			left: true
			right: true
		}
		exclusiveZone: 0
		focusable: true
		aboveWindows: true
		color: "transparent"
		WlrLayershell.namespace: "quickshell-power"
		WlrLayershell.layer: WlrLayer.Overlay
		WlrLayershell.keyboardFocus: root.opened ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

		Shortcut { sequence: "Escape"; context: Qt.WindowShortcut; onActivated: root.close() }
		Shortcut { sequence: "Left"; enabled: root.opened; onActivated: root.move(-1) }
		Shortcut { sequence: "Right"; enabled: root.opened; onActivated: root.move(1) }
		Shortcut { sequence: "h"; enabled: root.opened; onActivated: root.move(-1) }
		Shortcut { sequence: "l"; enabled: root.opened; onActivated: root.move(1) }
		Shortcut { sequence: "Up"; enabled: root.opened; onActivated: root.move(-1) }
		Shortcut { sequence: "Down"; enabled: root.opened; onActivated: root.move(1) }
		Shortcut { sequence: "Return"; enabled: root.opened; onActivated: root.runSelected() }
		Shortcut { sequence: "Enter"; enabled: root.opened; onActivated: root.runSelected() }
		Shortcut { sequence: "1"; enabled: root.opened; onActivated: root.runIndex(0) }
		Shortcut { sequence: "2"; enabled: root.opened; onActivated: root.runIndex(1) }
		Shortcut { sequence: "3"; enabled: root.opened; onActivated: root.runIndex(2) }
		Shortcut { sequence: "4"; enabled: root.opened; onActivated: root.runIndex(3) }
		Shortcut { sequence: "5"; enabled: root.opened; onActivated: root.runIndex(4) }

		Rectangle {
			anchors.fill: parent
			color: Qt.alpha(Colors.background, 0.48 * root.reveal)

			MouseArea {
				anchors.fill: parent
				onClicked: root.close()
			}
		}

		// Compact centered matte card — no full width, no outer border.
		Rectangle {
			id: card

			anchors.centerIn: parent
			width: Math.min(720, parent.width - 64)
			height: 152
			radius: 10
			color: UiPrefs.surface
			opacity: root.reveal

			transform: Translate {
				y: (1 - root.reveal) * 14
			}

			MouseArea {
				anchors.fill: parent
			}

			Column {
				anchors {
					fill: parent
					margins: 20
				}
				spacing: 14

				Item {
					width: parent.width
					height: 20

					Text {
						anchors.left: parent.left
						anchors.verticalCenter: parent.verticalCenter
						text: "Power"
						color: Colors.foreground
						font.family: UiPrefs.displayFont
						font.pixelSize: 15
						font.weight: Font.DemiBold
					}

					Text {
						anchors.right: parent.right
						anchors.verticalCenter: parent.verticalCenter
						text: "1–5  ·  Arrows  ·  Enter  ·  Esc"
						color: Qt.alpha(Colors.foreground, 0.42)
						font.family: UiPrefs.font
						font.pixelSize: 11
					}
				}

				Row {
					id: buttons

					width: parent.width
					height: parent.height - 34
					spacing: 8

					readonly property real colWidth: (width - spacing * (root.actions.length - 1)) / Math.max(1, root.actions.length)

					Repeater {
						model: root.actions

						delegate: Rectangle {
							id: button

							required property var modelData
							required property int index

							readonly property bool destructive: modelData.destructive === true
							readonly property bool selected: index === root.selectedIndex
							readonly property color tone: destructive ? Colors.error : Colors.accent

							width: buttons.colWidth
							height: buttons.height
							radius: 8
							color: button.selected
								? Qt.alpha(button.tone, 0.16)
								: UiPrefs.surfaceRaised

							Behavior on color {
								ColorAnimation {
									duration: UiPrefs.animDuration(110)
									easing.type: Easing.OutCubic
								}
							}

							Rectangle {
								anchors {
									bottom: parent.bottom
									horizontalCenter: parent.horizontalCenter
									bottomMargin: 8
								}
								width: button.selected ? 24 : 0
								height: 2
								radius: 1
								color: button.tone
								opacity: button.selected ? 1 : 0

								Behavior on width {
									NumberAnimation {
										duration: UiPrefs.animDuration(120)
										easing.type: Easing.OutCubic
									}
								}
							}

							Column {
								anchors.centerIn: parent
								anchors.verticalCenterOffset: -2
								spacing: 2

								Text {
									anchors.horizontalCenter: parent.horizontalCenter
									text: button.modelData.label
									color: button.destructive
										? (button.selected ? Colors.error : Qt.alpha(Colors.error, 0.85))
										: (button.selected ? Colors.foreground : Qt.alpha(Colors.foreground, 0.86))
									textFormat: Text.PlainText
									font.family: UiPrefs.displayFont
									font.pixelSize: 15
									font.weight: button.selected ? Font.DemiBold : Font.Medium
								}

								Text {
									anchors.horizontalCenter: parent.horizontalCenter
									text: button.modelData.detail
									color: Qt.alpha(Colors.foreground, button.selected ? 0.60 : 0.38)
									textFormat: Text.PlainText
									font.family: UiPrefs.font
									font.pixelSize: 11
								}
							}

							MouseArea {
								anchors.fill: parent
								hoverEnabled: true
								cursorShape: Qt.PointingHandCursor
								onEntered: root.selectedIndex = button.index
								onClicked: root.run(button.modelData.command)
							}
						}
					}
				}
			}
		}
	}
}
