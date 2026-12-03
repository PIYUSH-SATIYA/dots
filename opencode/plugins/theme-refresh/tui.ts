import { unwatchFile, watchFile } from "node:fs"
import { Plugin } from "@opencode/plugin/tui"

const marker = `${process.env.HOME ?? ""}/.cache/theme-system/opencode-refresh`

export default Plugin.define({
  id: "theme-refresh",
  setup() {
    const refresh = () => {
      process.stdin.emit("data", Buffer.from("\x1b[?997;1n"))
    }

    watchFile(marker, { interval: 100 }, refresh)
    return () => unwatchFile(marker, refresh)
  },
})
