pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
	id: root

	readonly property var palette: themeData.colors ? themeData.colors : ({})
	readonly property var specialColors: themeData.special ? themeData.special : ({})
	readonly property var derivedColors: themeData.derived ? themeData.derived : ({})

	// A short, change-triggered crossfade makes a theme switch feel cohesive.
	// Behaviors do nothing while the watched palette is unchanged.
	property color background: root.specialColors.background ? root.specialColors.background : "#111c18"
	Behavior on background { ColorAnimation { duration: 160; easing.type: Easing.OutCubic } }
	property color foreground: root.specialColors.foreground ? root.specialColors.foreground : "#c1c497"
	Behavior on foreground { ColorAnimation { duration: 160; easing.type: Easing.OutCubic } }
	property color cursor: root.specialColors.cursor ? root.specialColors.cursor : "#d7c995"
	Behavior on cursor { ColorAnimation { duration: 160; easing.type: Easing.OutCubic } }

	property color color0: root.palette.color0 ? root.palette.color0 : "#23372b"
	Behavior on color0 { ColorAnimation { duration: 160; easing.type: Easing.OutCubic } }
	property color color1: root.palette.color1 ? root.palette.color1 : "#ff5345"
	Behavior on color1 { ColorAnimation { duration: 160; easing.type: Easing.OutCubic } }
	property color color2: root.palette.color2 ? root.palette.color2 : "#549e6a"
	Behavior on color2 { ColorAnimation { duration: 160; easing.type: Easing.OutCubic } }
	property color color3: root.palette.color3 ? root.palette.color3 : "#459451"
	Behavior on color3 { ColorAnimation { duration: 160; easing.type: Easing.OutCubic } }
	property color color4: root.palette.color4 ? root.palette.color4 : "#509475"
	Behavior on color4 { ColorAnimation { duration: 160; easing.type: Easing.OutCubic } }
	property color color5: root.palette.color5 ? root.palette.color5 : "#d2689c"
	Behavior on color5 { ColorAnimation { duration: 160; easing.type: Easing.OutCubic } }
	property color color6: root.palette.color6 ? root.palette.color6 : "#2dd5b7"
	Behavior on color6 { ColorAnimation { duration: 160; easing.type: Easing.OutCubic } }
	property color color7: root.palette.color7 ? root.palette.color7 : "#f6f5dd"
	Behavior on color7 { ColorAnimation { duration: 160; easing.type: Easing.OutCubic } }
	property color color8: root.palette.color8 ? root.palette.color8 : "#53685b"
	Behavior on color8 { ColorAnimation { duration: 160; easing.type: Easing.OutCubic } }
	property color color9: root.palette.color9 ? root.palette.color9 : "#db9f9c"
	Behavior on color9 { ColorAnimation { duration: 160; easing.type: Easing.OutCubic } }
	property color color10: root.palette.color10 ? root.palette.color10 : "#63b07a"
	Behavior on color10 { ColorAnimation { duration: 160; easing.type: Easing.OutCubic } }
	property color color11: root.palette.color11 ? root.palette.color11 : "#e5c736"
	Behavior on color11 { ColorAnimation { duration: 160; easing.type: Easing.OutCubic } }
	property color color12: root.palette.color12 ? root.palette.color12 : "#acd4cf"
	Behavior on color12 { ColorAnimation { duration: 160; easing.type: Easing.OutCubic } }
	property color color13: root.palette.color13 ? root.palette.color13 : "#75bbb3"
	Behavior on color13 { ColorAnimation { duration: 160; easing.type: Easing.OutCubic } }
	property color color14: root.palette.color14 ? root.palette.color14 : "#8cd3cb"
	Behavior on color14 { ColorAnimation { duration: 160; easing.type: Easing.OutCubic } }
	property color color15: root.palette.color15 ? root.palette.color15 : "#9eebb3"
	Behavior on color15 { ColorAnimation { duration: 160; easing.type: Easing.OutCubic } }

	readonly property color accent: root.specialColors.accent ? root.specialColors.accent : root.color4
	readonly property color muted: root.derivedColors.muted ? root.derivedColors.muted : color8
	readonly property color warning: root.derivedColors.warning ? root.derivedColors.warning : color3
	readonly property color error: root.derivedColors.error ? root.derivedColors.error : color1
	readonly property color success: root.derivedColors.success ? root.derivedColors.success : color2
	readonly property color blue: color4
	readonly property color workspace: color7
	readonly property color separator: Qt.alpha(muted, 0.35)

	// Shared frosted-glass tints so the bar and Life drawer always match.
	readonly property color barGlass: Qt.alpha(root.color0, 0.45)
	readonly property color lifeGlass: Qt.alpha(root.color0, 0.58)

	FileView {
		id: colorsFile
		path: Quickshell.env("HOME") + "/.config/theme-system/generated/palette.json"
		watchChanges: true
		printErrors: false
		onFileChanged: reload()

		JsonAdapter {
			id: themeData
			property var colors: ({})
			property var special: ({})
			property var derived: ({})
		}
	}
}
