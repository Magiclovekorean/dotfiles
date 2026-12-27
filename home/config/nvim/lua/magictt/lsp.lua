local keymap = vim.keymap -- for conciseness
vim.api.nvim_create_autocmd("LspAttach", {
  group = vim.api.nvim_create_augroup("UserLspConfig", {}),
  callback = function(ev)
    -- Buffer local mappings.
    -- See `:help vim.lsp.*` for documentation on any of the below functions
    local opts = { buffer = ev.buf, silent = true }

    -- set keybinds
    opts.desc = "Show LSP references"
    keymap.set("n", "gR", "<cmd>Telescope lsp_references<CR>", opts) -- show definition, references

    opts.desc = "Go to declaration"
    keymap.set("n", "gD", vim.lsp.buf.declaration, opts) -- go to declaration

    opts.desc = "Show LSP definition"
    keymap.set("n", "gd", vim.lsp.buf.definition, opts) -- show lsp definition

    opts.desc = "Show LSP implementations"
    keymap.set("n", "gi", "<cmd>Telescope lsp_implementations<CR>", opts) -- show lsp implementations

    opts.desc = "Show LSP type definitions"
    keymap.set("n", "gt", "<cmd>Telescope lsp_type_definitions<CR>", opts) -- show lsp type definitions

    opts.desc = "See available code actions"
    keymap.set({ "n", "v" }, "<leader>ca", vim.lsp.buf.code_action, opts) -- see available code actions, in visual mode will apply to selection

    opts.desc = "Smart rename"
    keymap.set("n", "<leader>rn", vim.lsp.buf.rename, opts) -- smart rename

    opts.desc = "Show buffer diagnostics"
    keymap.set("n", "<leader>D", "<cmd>Telescope diagnostics bufnr=0<CR>", opts) -- show  diagnostics for file


    keymap.set("n", "<leader>d", vim.diagnostic.open_float, opts) -- show diagnostics for line

    opts.desc = "Go to previous diagnostic"
    keymap.set("n", "[d", function()
      vim.diagnostic.jump({ count = -1, float = true })
    end, opts) -- jump to previous diagnostic in buffer
    --
    opts.desc = "Go to next diagnostic"
    keymap.set("n", "]d", function()
      vim.diagnostic.jump({ count = 1, float = true })
    end, opts) -- jump to next diagnostic in buffer

    opts.desc = "Show documentation for what is under cursor"
    keymap.set("n", "K", vim.lsp.buf.hover, opts) -- show documentation for what is under cursor

    opts.desc = "Restart LSP"
    keymap.set("n", "<leader>rs", ":LspRestart<CR>", opts) -- mapping to restart lsp if necessary

    -- highlight references under cursor
    local client = vim.lsp.get_client_by_id(ev.data.client_id)
    if client and client:supports_method("textDocument/documentHighlight") then
      local highlight_augroup = vim.api.nvim_create_augroup("UserLspHighlight", { clear = false })
      vim.api.nvim_create_autocmd({ "CursorHold", "CursorHoldI" }, {
        buffer = ev.buf,
        group = highlight_augroup,
        callback = vim.lsp.buf.document_highlight,
      })
      vim.api.nvim_create_autocmd({ "CursorMoved", "CursorMovedI" }, {
        buffer = ev.buf,
        group = highlight_augroup,
        callback = vim.lsp.buf.clear_references,
      })
    end
  end,
})

-- vim.lsp.inlay_hint.enable(true)

local severity = vim.diagnostic.severity

vim.diagnostic.config({
  virtual_text = true,
  severity_sort = true,
  float = {
    style = "minimal",
    border = "rounded",
    source = "if_many",
    header = "",
    prefix = "",
  },
  signs = {
    text = {
      [severity.ERROR] = " ",
      [severity.WARN] = " ",
      [severity.HINT] = "󰠠 ",
      [severity.INFO] = " ",
    },
  },
})

-- nicer floating previews (hover, signature help, etc.)
local orig = vim.lsp.util.open_floating_preview
---@diagnostic disable-next-line: duplicate-set-field
function vim.lsp.util.open_floating_preview(contents, syntax, opts, ...)
  local has_content = false
  for _, line in ipairs(contents) do
    if line ~= "" then
      has_content = true
      break
    end
  end
  if not has_content then
    return
  end

  opts = opts or {}
  opts.border = opts.border or "rounded"
  opts.max_width = opts.max_width or 80
  opts.max_height = opts.max_height or 24
  opts.wrap = opts.wrap ~= false

  -- ipynb.nvim edits cells in a float sized to the cell content. A
  -- cursor-relative preview gets clamped to that tiny height, so anchor it to
  -- the editor instead and reposition it near the cursor after opening.
  local cursor_screen
  if vim.b[0].ipynb_is_edit_buffer and vim.api.nvim_win_get_config(0).relative ~= "" then
    local cursor = vim.api.nvim_win_get_cursor(0)
    local pos = vim.fn.screenpos(0, cursor[1], cursor[2] + 1)
    if pos.row > 0 and pos.col > 0 then
      cursor_screen = pos
      opts.relative = "editor"
      opts.anchor_bias = nil
      opts.offset_x = 0
      opts.offset_y = 0
    end
  end

  -- A rounded/bordered float needs 2 rows. In tiny windows the available
  -- height is clamped to 0, which makes nvim_open_win() throw.
  local lines_above = vim.fn.winline() - 1
  local lines_below = vim.fn.winheight(0) - lines_above
  if opts.relative == "mouse" then
    lines_above = vim.fn.getmousepos().line - 1
    lines_below = vim.fn.winheight(0) - lines_above
  elseif opts.relative == "editor" then
    lines_above = 0
    lines_below = vim.o.lines
  end

  local available = math.max(lines_above, lines_below)
  if opts.anchor_bias == "above" and lines_above <= 2 then
    available = lines_above
  elseif opts.anchor_bias == "below" and lines_below <= 2 then
    available = lines_below
  end
  if available <= 2 then
    opts.border = "none"
  end

  local bufnr, winid = orig(contents, syntax, opts, ...)

  if cursor_screen and winid and vim.api.nvim_win_is_valid(winid) then
    local config = vim.api.nvim_win_get_config(winid)
    local extra = (opts.border ~= "" and opts.border ~= "none") and 2 or 0
    local width = config.width + extra
    local height = config.height + extra

    local row = cursor_screen.row
    if row + height > vim.o.lines then
      row = cursor_screen.row - 1 - height
    end
    row = math.max(0, math.min(row, math.max(vim.o.lines - height, 0)))

    local col = math.max(0, math.min(cursor_screen.col - 1, math.max(vim.o.columns - width, 0)))

    vim.api.nvim_win_set_config(winid, {
      relative = "editor",
      row = row,
      col = col,
      anchor = "NW",
    })
  end

  return bufnr, winid
end
