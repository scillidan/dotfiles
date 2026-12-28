require("docset").setup({
  -- docset_dirs defaults to $DOCSET_DIR, then platform default docset dirs
  include_documents = { },
  exclude_documents = { "Linux Man Pages" },
  browser = { "reader", { "links", "-dump" } },
  -- picker = "telescope"
})
