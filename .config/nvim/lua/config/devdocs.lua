require("devdocs").setup({
  ensure_installed = {
    "html",
    "css",
    "javascript",
    "http"
  },
  browser = "reader",
  include_documents = {
    "godot~4.6",
    "godot~4.7",
    "love"
  },
  exclude_documents = {
    "Linux Man Pages"
  },
  -- picker = "telescope",
})
