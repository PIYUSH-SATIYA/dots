pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower

// Shared UI design tokens and animation preferences for all Quickshell menus.
// "auto" disables animations automatically when PowerProfiles is in PowerSaver
// mode (zero polling — reactive DBus signal). "on"/"off" override it manually.
Singleton {
	id: root

	// "auto" | "on" | "off"
	property string animationMode: "auto"

	readonly property bool powerSaver: PowerProfiles.profile === PowerProfile.PowerSaver
	readonly property bool animationsEnabled: root.animationMode === "on"
		? true
		: (root.animationMode === "off" ? false : !root.powerSaver)

	readonly property string animationLabel: root.animationMode === "auto"
		? (root.powerSaver ? "AUTO·OFF" : "AUTO")
		: root.animationMode.toUpperCase()

	// Typography: crisp proportional sans for UI, icons only via Nerd Font Propo.
	readonly property string font: "Inter"
	readonly property string displayFont: "Inter Display"
	readonly property string iconFont: "CaskaydiaCove Nerd Font Propo"
	readonly property string monoFont: "CaskaydiaCove Nerd Font Mono"

	// Frosted glass surface tokens — translucent enough to feel light while
	// pairing with Hyprland blur (size 6, passes 3, xray false) so contents
	// stay crisp and legible without explicit border boxes.
	readonly property color surface: Qt.alpha(Colors.color0, 0.62)
	readonly property color surfaceDeep: Qt.alpha(Colors.background, 0.68)
	readonly property color surfaceRaised: Qt.alpha(Colors.foreground, 0.08)
	readonly property color surfaceHover: Qt.alpha(Colors.foreground, 0.12)
	readonly property color surfaceSelected: Qt.alpha(Colors.accent, 0.19)
	readonly property color backdrop: Qt.alpha(Colors.background, 0.12)

	readonly property string prefsPath: Quickshell.env("HOME") + "/.local/state/quickshell/ui-prefs.json"

	function animDuration(ms) {
		return root.animationsEnabled ? ms : 0
	}

	function setAnimationMode(mode) {
		const normalized = String(mode || "").toLowerCase()
		if (normalized !== "auto" && normalized !== "on" && normalized !== "off")
			return
		root.animationMode = normalized
		root.savePrefs()
	}

	function cycleAnimationMode() {
		if (root.animationMode === "auto")
			root.setAnimationMode("off")
		else if (root.animationMode === "off")
			root.setAnimationMode("on")
		else
			root.setAnimationMode("auto")
	}

	function toggleAnimations() {
		root.setAnimationMode(root.animationsEnabled ? "off" : "on")
	}

	function savePrefs() {
		saveProcess.modeValue = root.animationMode
		saveProcess.running = true
	}

	FileView {
		id: prefsFile

		path: root.prefsPath
		printErrors: false

		onLoaded: {
			try {
				const parsed = JSON.parse(prefsFile.text())
				if (parsed && (parsed.animationMode === "auto" || parsed.animationMode === "on" || parsed.animationMode === "off"))
					root.animationMode = parsed.animationMode
			} catch (e) {
				// Keep default "auto" when file is missing or malformed.
			}
		}
	}

	Process {
		id: saveProcess

		property string modeValue: "auto"

		command: [
			"bash",
			"-c",
			"mkdir -p \"$(dirname \"$1\")\" && printf '{\"animationMode\":\"%s\"}\\n' \"$2\" > \"$1\"",
			"ui-prefs-save",
			root.prefsPath,
			saveProcess.modeValue
		]
	}
}
