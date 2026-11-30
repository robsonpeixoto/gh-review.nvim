-- Glyphs the UI draws, from a built-in set or a map the user configured.

local M = {}

-- Each sync icon fills one cell, so the blank shown for an in-sync file keeps
-- the columns aligned.
M.SETS = {
  ascii = {
    behind      = "!",
    unviewed    = "-",
    viewed      = "x",
    dismissed   = "~",
    sync_remote = "v",
    sync_local  = "*",
    thread      = "#",
  },
  -- Written as escapes so no editor mangles them.
  nerdicons = {
    behind      = "\u{f071}",  -- nf-fa-warning
    unviewed    = "\u{F0131}", -- nf-md-checkbox_blank_outline
    viewed      = "\u{F0132}", -- nf-md-checkbox_marked
    dismissed   = "\u{F0856}", -- nf-md-checkbox_intermediate
    sync_remote = "\u{F0162}", -- nf-md-cloud_download
    sync_local  = "\u{F03EB}", -- nf-md-pencil
    thread      = "\u{F0182}", -- nf-md-comment_outline
  },
}

-- Neither mini.icons nor nvim-web-devicons has a warning icon, but both draw
-- from a Nerd Font, so either one being present means that font is installed.
function M.has_nerd_font()
  if vim.g.have_nerd_font ~= nil then return vim.g.have_nerd_font == true end
  if _G.MiniIcons then return true end
  return (pcall(require, "nvim-web-devicons"))
end

-- Required here, not at load, because config requires this module for SETS.
function M.get(name)
  local option = require("gh_review.config").options.icons
  if type(option) == "table" then return option[name] end
  local set = option or (M.has_nerd_font() and "nerdicons" or "ascii")
  return M.SETS[set][name]
end

return M
