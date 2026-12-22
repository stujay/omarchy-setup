-- Ported from your NvChad config — converts YYYY-MM-DD under cursor to
-- a human-readable date like "24 January 2026"

local M = {}

local months = {
  "January", "February", "March", "April", "May", "June",
  "July", "August", "September", "October", "November", "December",
}

local function convert_date(date)
  local y, m, d = date:match("^(%d+)-(%d+)-(%d+)$")
  if not y then
    return nil
  end
  return d .. " " .. months[tonumber(m)] .. " " .. y
end

function M.convert_date_under_cursor()
  local line = vim.api.nvim_get_current_line()
  local col = vim.api.nvim_win_get_cursor(0)[2]
  local date = line:match("(%d%d%d%d%-%d%d%-%d%d)", math.max(col - 10, 0) + 1)
  if not date then
    return
  end
  local converted = convert_date(date)
  if converted then
    vim.api.nvim_put({ converted }, "l", true, false)
  end
end

return M