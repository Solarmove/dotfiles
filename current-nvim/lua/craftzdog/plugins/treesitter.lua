local TS = require("nvim-treesitter")
if type(TS.install) ~= "function" or type(TS.get_installed) ~= "function" then
	local paths = vim.list_extend(
		vim.api.nvim_get_runtime_file("lua/nvim-treesitter.lua", true),
		vim.api.nvim_get_runtime_file("lua/nvim-treesitter/init.lua", true)
	)
	error("Incompatible nvim-treesitter module; runtime candidates:\n" .. table.concat(paths, "\n"))
end

if vim.fn.has("win32") == 1 and vim.fn.executable("cl.exe") == 0 then
	vim.env.CC = "gcc"
end

local ensure_installed = {
	"astro",
	"bash",
	"c",
	"cmake",
	"cpp",
	"css",
	"diff",
	"fish",
	"gitignore",
	"go",
	"graphql",
	"html",
	"http",
	"java",
	"javascript",
	"jsdoc",
	"json",
	"lua",
	"luadoc",
	"luap",
	"markdown",
	"markdown_inline",
	"php",
	"printf",
	"python",
	"query",
	"regex",
	"rust",
	"scss",
	"sql",
	"svelte",
	"toml",
	"tsx",
	"typescript",
	"vim",
	"vimdoc",
	"xml",
	"yaml",
}

local function install_parsers()
	TS.install(ensure_installed)
end

-- Wait for mason-tool-installer to finish before compiling parsers
if vim.env.DOTFILES_NVIM_INSTALL == "1" then
	-- The installer waits explicitly after Mason has installed tree-sitter-cli.
	_G.dotfiles_install_parsers = function()
		return TS.install(ensure_installed):wait(1800000)
	end
elseif vim.fn.executable("tree-sitter") == 1 then
	install_parsers()
else
	vim.api.nvim_create_autocmd("User", {
		pattern = "MasonToolsUpdateCompleted",
		once = true,
		callback = install_parsers,
	})
end

require("treesitter-autoinstall").setup()

-- MDX has no parser of its own; render it with the Markdown one.
vim.filetype.add({
	extension = {
		mdx = "mdx",
	},
})
vim.treesitter.language.register("markdown", "mdx")

-- Indentation: deliberately NOT using nvim-treesitter's experimental indentexpr.
-- It put the cursor at column 0 after `{`/`(` in TS/JS and under-indented Lua,
-- so Enter landed at the wrong place. Neovim's bundled filetype indent scripts
-- (plus autoindent/smartindent) behave correctly.

-- Hook
local hooks = function(ev)
	local name, kind = ev.data.spec.name, ev.data.kind
	if name == "nvim-treesitter" and (kind == "install" or kind == "update") then
		vim.cmd("TSUpdate")
	end
end
vim.api.nvim_create_autocmd("PackChanged", { callback = hooks })
