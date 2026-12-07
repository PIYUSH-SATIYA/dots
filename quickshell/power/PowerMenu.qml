import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "../services"

// Horizontal power menu. Selection is shared by mouse and keyboard: hover
// moves it, arrows move it, Enter runs it. The buttons are text-only, with no
// icon or per-button border.
Scope {
	id: root

	property bool opened: false
	property int selectedIndex: 0

	readonly property var actions: [
		{
			label: "Lock",
			command: ["hyprlock"]
		},
		{
			label: "Suspend",
			command: ["sh", "-c", "pidof hyprlock >/dev/null || (hyprlock &); sleep 1; systemctl suspend"]
		},
		{
			label: "Logout",
			command: ["sh", "-c", "hyprctl dispatch 'hl.dsp.exit()'"]
		},
		{
			label: "Reboot",
			command: ["systemctl", "reboot"]
		},
		{
			label: "Power off",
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

	function runSelected() {
		root.run(root.actions[root.selectedIndex].command)
	}

	function run(command) {
		root.close()
		Quickshell.execDetached(command)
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

		visible: root.opened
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

		Shortcut {
			sequence: "Escape"
			context: Qt.WindowShortcut
			onActivated: root.close()
		}

		Shortcut {
			sequence: "Left"
			enabled: root.opened
			onActivated: root.actions.length > 0 && root.move(-1)
		}

		Shortcut {
			sequence: "Right"
			enabled: root.opened
			onActivated: root.actions.length > 0 && root.move(1)
		}

		Shortcut {
			sequence: "Up"
			enabled: root.opened
			onActivated: root.actions.length > 0 && root.move(-1)
		}

		Shortcut {
			sequence: "Down"
			enabled: root.opened
			onActivated: root.actions.length > 0 && root.move(1)
		}

		Shortcut {
			sequence: "Return"
			enabled: root.opened
			onActivated: root.actions.length > 0 && root.runSelected()
		}

		Shortcut {
			sequence: "Enter"
			enabled: root.opened
			onActivated: root.actions.length > 0 && root.runSelected()
		}

		Rectangle {
			anchors.fill: parent
			color: Qt.alpha(Colors.background, 0.62)

			MouseArea {
				anchors.fill: parent
				onClicked: root.close()
			}
		}

		Rectangle {
			id: panel

			anchors.centerIn: parent
			width: 520
			height: 130
			radius: 0
			color: Colors.background
			border.width: 1
			border.color: Qt.alpha(Colors.foreground, 0.22)

			MouseArea {
				anchors.fill: parent
			}

			Column {
				anchors.fill: parent
				spacing: 0

				Item {
					width: parent.width
					height: 32

					Text {
						anchors {
							left: parent.left
							verticalCenter: parent.verticalCenter
							leftMargin: 12
						}
						text: "power"
						color: Colors.accent
						font.family: Tui.font
						font.pixelSize: 13
						font.weight: Font.DemiBold
					}

					Text {
						anchors {
							right: parent.right
							verticalCenter: parent.verticalCenter
							rightMargin: 12
						}
						text: "←→ move   ⏎ run   esc close"
						color: Colors.muted
						opacity: 0.85
						font.family: Tui.font
						font.pixelSize: 11
					}
				}

				Item {
					width: parent.width
					height: 98

					Row {
						id: buttons

						anchors.fill: parent
						anchors.leftMargin: 12
						anchors.rightMargin: 12
						anchors.topMargin: 6
						anchors.bottomMargin: 12
						spacing: 8

						Repeater {
							model: root.actions

							delegate: Rectangle {
								id: button

								required property var modelData
								required property int index

								readonly property bool destructive: modelData.destructive === true
								readonly property bool selected: index === root.selectedIndex

								width: (buttons.width - buttons.spacing * (root.actions.length - 1)) / root.actions.length
								height: buttons.height
								radius: 0
								color: selected
									? Qt.alpha(destructive ? Colors.error : Colors.foreground, 0.12)
									: "transparent"

								Text {
									anchors.centerIn: parent
									text: button.modelData.label
									color: button.destructive
										? Colors.error
										: (button.selected ? Colors.accent : Colors.foreground)
									textFormat: Text.PlainText
									font.family: Tui.font
									font.pixelSize: 15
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
}
