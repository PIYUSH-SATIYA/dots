import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower
import Quickshell.Wayland
import "../services"

// Asymmetric session power sheet: live session context (time, date, uptime,
// power mode) on the left; a ranked vertical action list on the right instead
// of five identical boxes. Solid calm matte surface, zero border lines.
Scope {
	id: root

	property bool opened: false
	property int selectedIndex: 0
	property real reveal: 0
	property string uptimeText: ""
	property string nowTime: Qt.formatDateTime(new Date(), "HH:mm")
	property string nowDate: Qt.formatDateTime(new Date(), "dddd, d MMM")

	readonly property string profileLabel: PowerProfiles.profile === PowerProfile.PowerSaver
		? "Battery saver"
		: (PowerProfiles.profile === PowerProfile.Performance ? "Performance" : "Balanced")

	readonly property var actions: [
		{ key: "1", icon: "󰌾", label: "Lock", detail: "Secure session", command: ["hyprlock"] },
		{ key: "2", icon: "󰤄", label: "Suspend", detail: "Lock and sleep", command: ["sh", "-c", "pidof hyprlock >/dev/null || (hyprlock &); sleep 1; systemctl suspend"] },
		{ key: "3", icon: "󰍃", label: "Sign out", detail: "Exit Hyprland", command: ["sh", "-c", "hyprctl dispatch 'hl.dsp.exit()'"] },
		{ key: "4", icon: "󰜉", label: "Restart", detail: "Reboot machine", command: ["systemctl", "reboot"] },
		{ key: "5", icon: "󰐥", label: "Power off", detail: "Shut down completely", destructive: true, command: ["systemctl", "poweroff"] }
	]

	function refreshContext() {
		const now = new Date()
		root.nowTime = Qt.formatDateTime(now, "HH:mm")
		root.nowDate = Qt.formatDateTime(now, "dddd, d MMM")
		uptimeProc.running = true
	}

	function show() {
		root.selectedIndex = 0
		root.refreshContext()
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

	Process {
		id: uptimeProc

		command: ["uptime", "-p"]
		stdout: SplitParser {
			onRead: line => {
				const cleaned = String(line || "").replace(/^up\s+/, "").trim()
				if (cleaned)
					root.uptimeText = "Up " + cleaned
			}
		}
	}

	NumberAnimation {
		id: revealAnim

		target: root
		property: "reveal"
		easing.type: Easing.OutCubic
	}

	onOpenedChanged: {
		revealAnim.stop()
		const dur = UiPrefs.animDuration(root.opened ? 200 : 120)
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
		Shortcut { sequence: "Up"; enabled: root.opened; onActivated: root.move(-1) }
		Shortcut { sequence: "Down"; enabled: root.opened; onActivated: root.move(1) }
		Shortcut { sequence: "k"; enabled: root.opened; onActivated: root.move(-1) }
		Shortcut { sequence: "j"; enabled: root.opened; onActivated: root.move(1) }
		Shortcut { sequence: "Left"; enabled: root.opened; onActivated: root.move(-1) }
		Shortcut { sequence: "Right"; enabled: root.opened; onActivated: root.move(1) }
		Shortcut { sequence: "Return"; enabled: root.opened; onActivated: root.runSelected() }
		Shortcut { sequence: "Enter"; enabled: root.opened; onActivated: root.runSelected() }
		Shortcut { sequence: "1"; enabled: root.opened; onActivated: root.runIndex(0) }
		Shortcut { sequence: "2"; enabled: root.opened; onActivated: root.runIndex(1) }
		Shortcut { sequence: "3"; enabled: root.opened; onActivated: root.runIndex(2) }
		Shortcut { sequence: "4"; enabled: root.opened; onActivated: root.runIndex(3) }
		Shortcut { sequence: "5"; enabled: root.opened; onActivated: root.runIndex(4) }

		Rectangle {
			anchors.fill: parent
			color: Qt.alpha(Colors.background, 0.12 * root.reveal)

			MouseArea {
				anchors.fill: parent
				onClicked: root.close()
			}
		}

		// Asymmetric split card: session identity left, ranked action stack right.
		Rectangle {
			id: card

			anchors.centerIn: parent
			width: Math.min(620, parent.width - 48)
			height: 300
			radius: UiPrefs.radiusSheet
			color: UiPrefs.surface
			opacity: root.reveal

			transform: Translate {
				y: (1 - root.reveal) * 14
			}

			MouseArea {
				anchors.fill: parent
			}

			Row {
				anchors.fill: parent
				anchors.margins: 22
				spacing: 22

				// ── Left zone: live session identity ────────────────────────
				Rectangle {
					width: 228
					height: parent.height
					radius: UiPrefs.radiusControl
					color: UiPrefs.surfaceRaised

					Column {
						anchors {
							left: parent.left
							right: parent.right
							top: parent.top
							margins: 20
						}
						spacing: 4

						Text {
							text: "SESSION"
							color: Colors.accent
							font.family: UiPrefs.font
							font.pixelSize: 10
							font.weight: Font.Bold
							font.letterSpacing: 1.4
						}

						Item { width: 1; height: 6 }

						Text {
							text: root.nowTime
							color: Colors.foreground
							font.family: UiPrefs.displayFont
							font.pixelSize: 44
							font.weight: Font.Bold
						}

						Text {
							text: root.nowDate
							color: Qt.alpha(Colors.foreground, 0.62)
							font.family: UiPrefs.font
							font.pixelSize: 13
							font.weight: Font.Medium
						}
					}

					Column {
						anchors {
							left: parent.left
							right: parent.right
							bottom: parent.bottom
							margins: 20
						}
						spacing: 6

						Rectangle {
							width: modeText.implicitWidth + 18
							height: 24
							radius: UiPrefs.radiusSmall
							color: Qt.alpha(Colors.accent, 0.14)

							Text {
								id: modeText

								anchors.centerIn: parent
								text: root.profileLabel
								color: Colors.accent
								font.family: UiPrefs.font
								font.pixelSize: 11
								font.weight: Font.Medium
							}
						}

						Text {
							visible: root.uptimeText !== ""
							text: root.uptimeText
							color: Qt.alpha(Colors.foreground, 0.44)
							font.family: UiPrefs.font
							font.pixelSize: 11
						}
					}
				}

				// ── Right zone: ranked vertical action stack ────────────────
				Column {
					id: actionList

					width: parent.width - 228 - 22
					height: parent.height
					spacing: 6

					Repeater {
						model: root.actions

						delegate: Rectangle {
							id: item

							required property var modelData
							required property int index

							readonly property bool destructive: modelData.destructive === true
							readonly property bool selected: index === root.selectedIndex
							readonly property color tone: destructive ? Colors.error : Colors.accent

							width: actionList.width
							height: 46
							radius: 9
							color: item.selected
								? Qt.alpha(item.tone, 0.16)
								: "transparent"

							Behavior on color {
								ColorAnimation {
									duration: UiPrefs.animDuration(100)
									easing.type: Easing.OutCubic
								}
							}

							Row {
								anchors {
									left: parent.left
									right: keycap.left
									verticalCenter: parent.verticalCenter
									leftMargin: 14
									rightMargin: 10
								}
								spacing: 12

								Text {
									width: 20
									horizontalAlignment: Text.AlignHCenter
									anchors.verticalCenter: parent.verticalCenter
									text: item.modelData.icon
									color: item.destructive
										? (item.selected ? Colors.error : Qt.alpha(Colors.error, 0.72))
										: (item.selected ? Colors.accent : Qt.alpha(Colors.foreground, 0.56))
									font.family: UiPrefs.iconFont
									font.pixelSize: 16
								}

								Column {
									anchors.verticalCenter: parent.verticalCenter
									spacing: 0

									Text {
										text: item.modelData.label
										color: item.destructive
											? (item.selected ? Colors.error : Qt.alpha(Colors.error, 0.86))
											: (item.selected ? Colors.foreground : Qt.alpha(Colors.foreground, 0.86))
										font.family: UiPrefs.displayFont
										font.pixelSize: 14
										font.weight: item.selected ? Font.DemiBold : Font.Medium
									}

									Text {
										text: item.modelData.detail
										color: Qt.alpha(Colors.foreground, item.selected ? 0.56 : 0.34)
										font.family: UiPrefs.font
										font.pixelSize: 11
									}
								}
							}

							Rectangle {
								id: keycap

								anchors {
									right: parent.right
									rightMargin: 12
									verticalCenter: parent.verticalCenter
								}
								width: 22
								height: 22
								radius: UiPrefs.radiusSmall
								color: item.selected
									? Qt.alpha(item.tone, 0.22)
									: UiPrefs.surfaceRaised

								Text {
									anchors.centerIn: parent
									text: item.modelData.key
									color: item.selected ? item.tone : Qt.alpha(Colors.foreground, 0.44)
									font.family: UiPrefs.font
									font.pixelSize: 11
									font.weight: Font.DemiBold
								}
							}

							MouseArea {
								anchors.fill: parent
								hoverEnabled: true
								cursorShape: Qt.PointingHandCursor
								onEntered: root.selectedIndex = item.index
								onClicked: root.run(item.modelData.command)
							}
						}
					}
				}
			}
		}
	}
}
