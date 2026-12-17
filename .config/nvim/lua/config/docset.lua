local userhome = os.getenv("USERHOME")

require("docset").setup({
  docset_dirs = {
    vim.fn.expand(userhome .. "/.local/share/zeal"),
  },
  include_documents = { },
  exclude_documents = { "Linux Man Pages" },
  browser = { "reader", { "links", "-dump" } },
  -- picker = "telescope"
})
