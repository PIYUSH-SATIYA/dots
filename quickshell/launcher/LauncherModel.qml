import QtQuick
import "../services"
import "data/Utils.js" as Utils
import "data/Help.js" as HelpData

// Launcher data model: mode/query resolution, result scoring, and the
// selection index. No processes, timers, or visuals. The controller mutates
// catalog/remoteItems; the window reads the derived properties.
QtObject {
	id: model

	readonly property var prefixModes: ({
		"=": "calc",
		"/": "files",
		".": "symbols",
		"@": "web",
		">": "runner",
		":": "clipboard",
		"?": "keybinds",
		"`": "themes",
		"!": "wallpapers",
		"$": "windows",
	})
	readonly property var modeLabels: ({
		apps: "Applications",
		files: "Files",
		clipboard: "Clipboard",
		themes: "Themes",
		wallpapers: "Wallpapers",
		keybinds: "Keybinds",
		symbols: "Symbols",
		calc: "Calculator",
		web: "Web",
		runner: "Runner",
		windows: "Windows",
		help: "Help",
	})
	readonly property string effectiveMode: {
		if (LauncherHub.mode === "apps")
			return model.prefixModes[LauncherHub.query.charAt(0)] || "apps"

		return model.modeLabels[LauncherHub.mode] ? LauncherHub.mode : "apps"
	}
	readonly property string effectiveQuery: {
		if (LauncherHub.mode === "apps" && model.prefixModes[LauncherHub.query.charAt(0)])
			return LauncherHub.query.slice(1)

		return LauncherHub.query
	}
	readonly property bool remoteMode: model.effectiveMode === "files" || model.effectiveMode === "calc"
	readonly property bool specialMode: model.effectiveMode === "web" || model.effectiveMode === "runner" || model.effectiveMode === "help"
	readonly property string modeLabel: model.modeLabels[model.effectiveMode] || "Applications"
	readonly property string placeholderText: {
		if (model.effectiveMode === "files")
			return "Search files..."

		if (model.effectiveMode === "clipboard")
			return "Search clipboard..."

		if (model.effectiveMode === "calc")
			return "Enter an expression..."

		if (model.effectiveMode === "web")
			return "Search the web or enter a URL..."

		if (model.effectiveMode === "runner")
			return "Enter a command..."

		if (model.effectiveMode === "symbols")
			return "Search symbols..."

		if (model.effectiveMode === "wallpapers")
			return "Search wallpapers..."

		if (model.effectiveMode === "themes")
			return "Search themes..."

		return "Search applications..."
	}
	readonly property var helpItems: HelpData.items
	readonly property var results: model.computeResults()
	readonly property var selectedItem: model.results[model.selected] || null
	readonly property string wallpaperTheme: model.catalog.wallpaperTheme || ""
	readonly property var wallpaperItems: Array.isArray(model.catalog.wallpapers) ? model.catalog.wallpapers : []

	property var catalog: ({})
	property var remoteItems: []
	property string wallpaperScope: "theme"
	property int selected: 0
	property bool catalogLoaded: false
	property string message: ""

	function computeResults() {
		const query = Utils.normalize(model.effectiveQuery.trim())

		if (model.remoteMode)
			return model.remoteItems

		if (model.effectiveMode === "help")
			return model.helpItems

		if (model.effectiveMode === "web") {
			if (!query)
				return []

			const value = model.effectiveQuery.trim()
			const target = Utils.webUri(value)

			return [{
				kind: "web",
				name: value,
				subtitle: target,
				icon: "applications-internet",
				action: "web",
				arg: target,
				search: query,
			}]
		}

		if (model.effectiveMode === "runner") {
			if (!query)
				return []

			const value = model.effectiveQuery.trim()

			return [{
				kind: "runner",
				name: value,
				subtitle: "Run command",
				icon: "utilities-terminal",
				action: "runner",
				arg: value,
				search: query,
			}]
		}

		if (model.effectiveMode === "wallpapers") {
			const scoped = model.wallpaperScope === "all" || !model.wallpaperTheme
				? model.wallpaperItems
				: model.wallpaperItems.filter(entry => entry.theme === model.wallpaperTheme)

			return Utils.scoreItems(scoped, query)
		}

		return Utils.scoreItems(model.catalog[model.effectiveMode] || [], query)
	}

	function emptyText() {
		if (model.message)
			return model.message

		if (!model.catalogLoaded && !model.remoteMode && !model.specialMode)
			return "Loading..."

		if (model.effectiveMode === "web")
			return "Type a search or URL"

		if (model.effectiveMode === "runner")
			return "Type a command to run"

		if (model.remoteMode && !model.effectiveQuery.trim())
			return "Type to search " + model.modeLabel.toLowerCase()

		if (model.effectiveMode === "wallpapers" && model.catalogLoaded) {
			if (model.wallpaperScope === "theme" && model.wallpaperTheme)
				return "No wallpapers for " + Utils.prettyTheme(model.wallpaperTheme)

			return "No wallpapers found"
		}

		return "No results"
	}
}
