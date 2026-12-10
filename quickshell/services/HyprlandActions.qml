pragma Singleton

import QtQuick
import Quickshell

// Small shared surface for Hyprland actions used by shell components.
Singleton {
	function focusWindow(address) {
		const windowAddress = String(address || "").trim()

		// Window addresses come from hyprctl JSON. Restrict them to the
		// compositor's hexadecimal address form before building a Lua call.
		if (!/^0x[0-9a-f]+$/i.test(windowAddress)) {
			console.warn("hyprland: refusing invalid window address")
			return false
		}

		Quickshell.execDetached([
			"hyprctl",
			"dispatch",
			"hl.dsp.focus({ window = \"address:" + windowAddress + "\" })",
		])
		return true
	}
}
