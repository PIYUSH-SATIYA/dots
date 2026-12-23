local function read_file(path)
  local f = io.open(vim.fn.expand(path), "r")
  if not f then
    return nil
  end

  local value = f:read("*l")
  f:close()

  return value
end

-- theme-system/apply-theme.sh copies themes/<name>/nvim.txt here.
local startup_theme = read_file("~/.config/nvim/lua/current_theme.txt")

return {
  {
    "LazyVim/LazyVim",
    opts = { colorscheme = startup_theme },
  },
}
