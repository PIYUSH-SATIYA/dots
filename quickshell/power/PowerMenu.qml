import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "../services"

Scope {
	id: root

	property bool opened: false

	readonly property var actions: [
		{
			icon: "󰌾",
			label: "Lock",
			command: ["hyprlock"]
		},
		{
			icon: "󰒲",
			label: "Suspend",
			command: ["sh", "-c", "pidof hyprlock >/dev/null || (hyprlock &); sleep 1; systemctl suspend"]
		},
		{
			icon: "󰍃",
			label: "Logout",
			command: ["hyprctl", "dispatch", "hl.dsp.exit()"]
		},
		{
			icon: "󰜉",
			label: "Reboot",
			command: ["systemctl", "reboot"]
		},
		{
			icon: "󰐥",
			label: "Power off",
			destructive: true,
			command: ["systemctl", "poweroff"]
		}
	]

	function show() {
		root.opened = true
	}

	function close() {
		root.opened = false
	}

	function toggle() {
		root.opened = !root.opened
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

		Rectangle {
			anchors.fill: parent
			color: Qt.alpha(Colors.background, 0.55)

			MouseArea {
				anchors.fill: parent
				onClicked: root.close()
			}
		}

		Rectangle {
			id: panel

			anchors.centerIn: parent
			width: 440
			height: content.implicitHeight + 32
			radius: 14
			color: Qt.alpha(Colors.color0, 0.96)
			border.width: 1
			border.color: Colors.separator

			MouseArea {
				anchors.fill: parent
			}

			Column {
				id: content

				anchors {
					fill: parent
					margins: 16
				}
				spacing: 12

				Item {
					width: parent.width
					height: 20

					Text {
						anchors {
							left: parent.left
							verticalCenter: parent.verticalCenter
						}
						text: "Power"
						color: Colors.foreground
						font.family: "CaskaydiaCove Nerd Font Propo"
						font.pixelSize: 16
						font.weight: Font.DemiBold
					}

					Text {
						anchors {
							right: parent.right
							verticalCenter: parent.verticalCenter
						}
						text: "Esc to close"
						color: Colors.muted
						font.family: "CaskaydiaCove Nerd Font Propo"
						font.pixelSize: 11
					}
				}

				Row {
					id: buttons

					width: parent.width
					spacing: 8

					Repeater {
						model: root.actions

						delegate: Rectangle {
							required property var modelData

							width: (buttons.width - buttons.spacing * (root.actions.length - 1)) / root.actions.length
							height: 88
							radius: 10
							color: hover.containsMouse
								? Qt.alpha(modelData.destructive ? Colors.error : Colors.accent, 0.18)
								: Qt.alpha(Colors.foreground, 0.04)
							border.width: 1
							border.color: hover.containsMouse
								? Qt.alpha(modelData.destructive ? Colors.error : Colors.accent, 0.6)
								: Colors.separator

							Column {
								anchors.centerIn: parent
								spacing: 8

								Text {
									anchors.horizontalCenter: parent.horizontalCenter
									text: modelData.icon
									color: modelData.destructive ? Colors.error : Colors.accent
									font.family: "CaskaydiaCove Nerd Font Propo"
									font.pixelSize: 24
								}

								Text {
									anchors.horizontalCenter: parent.horizontalCenter
									text: modelData.label
									color: Colors.foreground
									font.family: "CaskaydiaCove Nerd Font Propo"
									font.pixelSize: 12
								}
							}

							MouseArea {
								id: hover

								anchors.fill: parent
								hoverEnabled: true
								cursorShape: Qt.PointingHandCursor
								onClicked: root.run(modelData.command)
							}
						}
					}
				}
			}
		}
	}
}
