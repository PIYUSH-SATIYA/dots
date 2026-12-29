import QtQuick
import Quickshell.Hyprland
import "../services"

Item {
	id: root

	readonly property int itemWidth: 26
	readonly property var workspaces: {
		const byId = {}
		for (const ws of Hyprland.workspaces.values) {
			if (ws.id > 0)
				byId[ws.id] = ws
		}
		const list = []
		for (let id = 1; id <= 5; ++id) {
			list.push(byId[id] ?? {
				id: id,
				name: String(id),
				focused: false,
				active: false,
				empty: true
			})
		}
		return list
	}
	readonly property int activeIndex: {
		for (let index = 0; index < root.workspaces.length; ++index) {
			if (root.workspaces[index].focused)
				return index
		}
		return -1
	}

	implicitWidth: row.implicitWidth
	implicitHeight: 28

	function focusWorkspace(name) {
		if (Hyprland.usingLua)
			Hyprland.dispatch('hl.dsp.focus({ workspace = "' + name + '" })')
		else
			Hyprland.dispatch("workspace " + name)
	}

	// One soft highlight that glides between workspaces instead of a chip on
	// every number.
	Rectangle {
		width: 22
		height: 18
		radius: 6
		color: Qt.alpha(Colors.accent, 0.13)
		opacity: root.activeIndex < 0 ? 0 : 1

		x: root.activeIndex * root.itemWidth + (root.itemWidth - width) / 2
		anchors.verticalCenter: parent.verticalCenter

		Behavior on x {
			NumberAnimation {
				duration: UiPrefs.animDuration(160)
				easing.type: Easing.OutCubic
			}
		}

		Behavior on opacity {
			NumberAnimation {
				duration: UiPrefs.animDuration(120)
			}
		}
	}

	Row {
		id: row

		Repeater {
			model: root.workspaces

			delegate: Item {
				id: workspace

				required property var modelData

				width: root.itemWidth
				height: 28

				Text {
					anchors.centerIn: parent
					text: workspace.modelData.id
					color: workspace.modelData.focused
						? Colors.accent
						: (workspace.modelData.empty ? Colors.muted : Colors.foreground)
					opacity: workspace.modelData.focused
						? 1
						: (workspace.modelData.empty ? 0.35 : (workspaceMouse.containsMouse ? 1 : 0.72))
					font.family: "CaskaydiaCove Nerd Font Propo"
					font.pixelSize: 14
					font.weight: workspace.modelData.focused ? Font.DemiBold : Font.Medium

					Behavior on opacity {
						NumberAnimation {
							duration: UiPrefs.animDuration(120)
						}
					}
				}

				MouseArea {
					id: workspaceMouse

					anchors.fill: parent
					cursorShape: Qt.PointingHandCursor
					hoverEnabled: true
					onClicked: root.focusWorkspace(workspace.modelData.id)
					onWheel: wheel => root.focusWorkspace(wheel.angleDelta.y > 0 ? "e-1" : "e+1")
				}
			}
		}
	}
}
