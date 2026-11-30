-- Tests for routing jumps out of the head pane (LSP go-to-definition,
-- references, <C-o>) back into the diff view.

local h = require("test.helpers")
local state = require("gh_review.state")
local diff = require("gh_review.diff")

local root = vim.fs.root(0, ".git")

-- Puts the real file `head` in the current window as the diff's head pane,
-- and records every diff.open call instead of fetching content.
local function setup(changed)
  state.reset()
  vim.cmd("silent! %bwipeout!")
  state.set_local_checkout(true)
  local nodes = {}
  for _, p in ipairs(changed) do nodes[#nodes + 1] = { path = p } end
  state.set_pr({ data = { repository = { pullRequest = {
    id = "PR_1", number = 1, title = "t", state = "OPEN",
    baseRefName = "main", baseRefOid = "a", headRefName = "f", headRefOid = "b",
    files = { nodes = nodes },
  } } } })

  vim.cmd("edit " .. vim.fn.fnameescape(root .. "/README.md"))
  local right = vim.api.nvim_get_current_buf()
  state.set_right_bufnr(right)
  state.set_diff_path("README.md")
  diff.follow_jumps(vim.api.nvim_get_current_win())

  local calls = {}
  local real_open = diff.open
  diff.open = function(path, opts) calls[#calls + 1] = { path = path, opts = opts } end
  return right, calls, function() diff.open = real_open end
end

-- Mimics vim.lsp.util.show_document: swap the buffer in, then set the cursor.
local function lsp_jump(rel, row, col)
  local buf = vim.fn.bufadd(root .. "/" .. rel)
  vim.fn.bufload(buf)
  local win = vim.api.nvim_get_current_win()
  vim.api.nvim_win_set_buf(win, buf)
  vim.api.nvim_win_set_cursor(win, { row, col })
  return buf
end

h.run_test("Jump to a changed file reopens it as a diff at the target", function()
  local right, calls, restore = setup({ "README.md", "lua/gh_review/win.lua" })
  lsp_jump("lua/gh_review/win.lua", 5, 2)
  vim.wait(200, function() return #calls > 0 end)
  restore()

  h.assert_equal(1, #calls, "diff.open called once")
  h.assert_equal("lua/gh_review/win.lua", calls[1].path)
  h.assert_equal(5, calls[1].opts.cursor[1])
  h.assert_equal(2, calls[1].opts.cursor[2])
  h.assert_equal(right, vim.api.nvim_get_current_buf(), "head buffer handed back to the window")
end)

h.run_test("Jump to a file outside the PR stays a plain jump", function()
  local _, calls, restore = setup({ "README.md" })
  local buf = lsp_jump("lua/gh_review/win.lua", 3, 0)
  vim.wait(100, function() return #calls > 0 end)
  restore()

  h.assert_equal(0, #calls, "diff.open not called")
  h.assert_equal(buf, vim.api.nvim_get_current_buf())
end)

h.run_test("Jump in another window is left alone", function()
  local _, calls, restore = setup({ "README.md", "lua/gh_review/win.lua" })
  vim.cmd("new")
  lsp_jump("lua/gh_review/win.lua", 3, 0)
  vim.wait(100, function() return #calls > 0 end)
  restore()
  vim.cmd("close")

  h.assert_equal(0, #calls, "diff.open not called")
end)

h.run_test("Jumps are not followed after the diff closes", function()
  local _, calls, restore = setup({ "README.md", "lua/gh_review/win.lua" })
  diff.close_diff()
  lsp_jump("lua/gh_review/win.lua", 3, 0)
  vim.wait(100, function() return #calls > 0 end)
  restore()

  h.assert_equal(0, #calls, "diff.open not called")
end)

h.write_results("/tmp/gh_review_test_follow_jumps.txt")
