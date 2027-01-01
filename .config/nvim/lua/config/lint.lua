local lint = require("lint")

lint.linters_by_ft = {
  dockerfile = { "hadolint" },
  markdown = { "rumdl", "vale" },
  sh = { "shellcheck" },
  html = { "prettier" },
  css = { "stylelint" },
  scss = { "stylelint" },
  yaml = { "yamllint" },
  ["*"] = { "codespell" }
}

-- rumdl 0.5 outputs JSON on stdout, not stderr.
lint.linters.rumdl.stream = "stdout"

local stylelint_configs = {
  ".stylelintrc", ".stylelintrc.json", ".stylelintrc.yaml", ".stylelintrc.yml",
  ".stylelintrc.js", ".stylelintrc.cjs", ".stylelintrc.mjs",
  "stylelint.config.js", "stylelint.config.cjs", "stylelint.config.mjs",
}
local function has_stylelint_config(buf)
  local dir = vim.fn.fnamemodify(vim.api.nvim_buf_get_name(buf), ":h")
  if #vim.fs.find(stylelint_configs, { path = dir, upward = true, limit = 1 }) > 0 then
    return true
  end
  for _, pkg in ipairs(vim.fs.find("package.json", { path = dir, upward = true, limit = 1 })) do
    local ok, data = pcall(vim.json.decode, table.concat(vim.fn.readfile(pkg), "\n"))
    if ok and data.stylelint ~= nil then return true end
  end
  return false
end

vim.api.nvim_create_autocmd({ "BufWritePost", "BufReadPost", "InsertLeave" }, {
  callback = function(args)
    lint.try_lint(nil, {
      filter = function(linter)
        return linter.name ~= "stylelint" or has_stylelint_config(args.buf)
      end,
    })
  end
})
