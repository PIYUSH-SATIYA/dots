import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "../services"

// Horizon power strip: an edge-to-edge frosted band matching the Life shelf's
// editorial language. Five hairline-divided columns share keyboard and mouse
// selection via a thin bottom accent rail; no nested boxes or pills.
Scope {
	id: root

	property bool opened: false
	property int selectedIndex: 0
	property real reveal: 0

	readonly property int bandHeight: 168
	readonly property int innerWidth: 960

	readonly property real lineProgress: Math.max(0, Math.min(1, root.reveal / 0.45))
	readonly property real bandProgress: Math.max(0, Math.min(1, (root.reveal - 0.15) / 0.65))
	readonly property real contentOpacity: Math.max(0, Math.min(1, (root.reveal - 0.28) / 0.55))

	readonly property var actions: [
		{
			key: "1",
			label: "Lock",
			detail: "hyprlock",
			command: ["hyprlock"]
		},
		{
			key: "2",
			label: "Suspend",
			detail: "lock + sleep",
			command: ["sh", "-c", "pidof hyprlock >/dev/null || (hyprlock &); sleep 1; systemctl suspend"]
		},
		{
			key: "3",
			label: "Logout",
			detail: "end session",
			command: ["sh", "-c", "hyprctl dispatch 'hl.dsp.exit()'"]
		},
		{
			key: "4",
			label: "Reboot",
			detail: "restart",
			command: ["systemctl", "reboot"]
		},
		{
			key: "5",
			label: "Power off",
			detail: "shut down",
			destructive: true,
			command: ["systemctl", "poweroff"]
		}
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
		duration: 280
		easing.type: Easing.OutCubic
	}

	onOpenedChanged: {
		revealAnim.stop()
		revealAnim.from = root.reveal
		revealAnim.to = root.opened ? 1 : 0
		revealAnim.duration = root.opened ? 300 : 180
		revealAnim.start()
	}

	IpcHandler {
		target: "power"

		function toggle() {
			root.toggle()
		}

		function open() {
			root.show()
		}

		function close() {
			root.close()
		}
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

		// Dimmed viewport backdrop; click anywhere outside the band to close.
		Rectangle {
			anchors.fill: parent
			color: Qt.alpha(Colors.background, 0.56 * root.reveal)

			MouseArea {
				anchors.fill: parent
				onClicked: root.close()
			}
		}

		// Opening hairline that expands across the horizon before the band opens.
		Rectangle {
			anchors.centerIn: parent
			width: parent.width * root.lineProgress
			height: 1
			color: Qt.alpha(Colors.accent, 0.65 * (1 - root.bandProgress))
			visible: opacity > 0
		}

		// Full-width frosted horizon band.
		Rectangle {
			id: band

			anchors.verticalCenter: parent.verticalCenter
			anchors.left: parent.left
			anchors.right: parent.right
			height: root.bandHeight * root.bandProgress
			color: Qt.alpha(Colors.color0, 0.62)
			clip: true

			// Swallow clicks inside the band.
			MouseArea {
				anchors.fill: parent
			}

			// Top hairline.
			Rectangle {
				anchors.top: parent.top
				anchors.left: parent.left
				anchors.right: parent.right
				height: 1
				color: Qt.alpha(Colors.foreground, 0.14)
			}

			// Bottom hairline.
			Rectangle {
				anchors.bottom: parent.bottom
				anchors.left: parent.left
				anchors.right: parent.right
				height: 1
				color: Qt.alpha(Colors.foreground, 0.14)
			}

			// Fixed-height inner editorial strip so the growing band clips cleanly.
			Item {
				anchors.horizontalCenter: parent.horizontalCenter
				anchors.verticalCenter: parent.verticalCenter
				width: Math.min(root.innerWidth, parent.width - 64)
				height: root.bandHeight
				opacity: root.contentOpacity

				// Micro-header row.
				Item {
					id: header

					anchors {
						top: parent.top
						left: parent.left
						right: parent.right
					}
					height: 44

					Rectangle {
						id: brandMark

						anchors.left: parent.left
						anchors.verticalCenter: parent.verticalCenter
						width: 6
						height: 6
						color: Colors.accent
					}

					Text {
						anchors {
							left: brandMark.right
							leftMargin: 8
							verticalCenter: brandMark.verticalCenter
						}
						text: "POWER"
						color: Colors.accent
						font.family: "CaskaydiaCove Nerd Font Mono"
						font.pixelSize: 11
						font.weight: Font.DemiBold
						font.letterSpacing: 2.2
					}

					Text {
						anchors {
							right: parent.right
							verticalCenter: parent.verticalCenter
						}
						text: "←→ / hl move   1–5 pick   ⏎ run   esc close"
						color: Qt.alpha(Colors.foreground, 0.42)
						font.family: "CaskaydiaCove Nerd Font Mono"
						font.pixelSize: 10
						font.weight: Font.Medium
						font.letterSpacing: 0.4
					}

					Rectangle {
						anchors.bottom: parent.bottom
						anchors.left: parent.left
						anchors.right: parent.right
						height: 1
						color: Qt.alpha(Colors.foreground, 0.10)
					}
				}

				// Five hairline-divided action columns.
				Row {
					id: buttons

					anchors {
						top: header.bottom
						bottom: parent.bottom
						left: parent.left
						right: parent.right
					}

					readonly property real colWidth: width / Math.max(1, root.actions.length)

					Repeater {
						model: root.actions

						delegate: Item {
							id: button

							required property var modelData
							required property int index

							readonly property bool destructive: modelData.destructive === true
							readonly property bool selected: index === root.selectedIndex
							readonly property color tone: destructive ? Colors.error : Colors.accent

							width: buttons.colWidth
							height: buttons.height

							// Subtle wash on the active column only.
							Rectangle {
								anchors.fill: parent
								color: button.selected
									? Qt.alpha(button.tone, 0.11)
									: "transparent"

								Behavior on color {
									ColorAnimation {
										duration: 120
										easing.type: Easing.OutCubic
									}
								}
							}

							// Left column divider.
							Rectangle {
								anchors.left: parent.left
								anchors.top: parent.top
								anchors.bottom: parent.bottom
								width: 1
								visible: button.index > 0
								color: Qt.alpha(Colors.foreground, 0.10)
							}

							// Active bottom rail.
							Rectangle {
								anchors.bottom: parent.bottom
								anchors.left: parent.left
								anchors.right: parent.right
								height: 2
								color: button.tone
								opacity: button.selected ? 1 : 0

								Behavior on opacity {
									NumberAnimation {
										duration: 120
										easing.type: Easing.OutCubic
									}
								}
							}

							// Top-left mono index key.
							Text {
								x: 20
								y: 18
								text: "0" + button.modelData.key
								color: button.selected
									? button.tone
									: Qt.alpha(Colors.foreground, 0.34)
								font.family: "CaskaydiaCove Nerd Font Mono"
								font.pixelSize: 10
								font.weight: Font.DemiBold
								font.letterSpacing: 0.8
							}

							// Label + quiet detail.
							Column {
								x: 20
								anchors.bottom: parent.bottom
								anchors.bottomMargin: 24
								width: parent.width - 40
								spacing: 3

								Text {
									text: button.modelData.label
									color: button.destructive
										? (button.selected ? Colors.error : Qt.alpha(Colors.error, 0.78))
										: (button.selected ? Colors.foreground : Qt.alpha(Colors.foreground, 0.80))
									textFormat: Text.PlainText
									font.family: "CaskaydiaCove Nerd Font Propo"
									font.pixelSize: 20
									font.weight: button.selected ? Font.Bold : Font.Medium
								}

								Text {
									text: button.modelData.detail
									color: Qt.alpha(Colors.foreground, button.selected ? 0.58 : 0.36)
									textFormat: Text.PlainText
									font.family: "CaskaydiaCove Nerd Font Mono"
									font.pixelSize: 10
									font.weight: Font.Medium
									font.letterSpacing: 0.4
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
