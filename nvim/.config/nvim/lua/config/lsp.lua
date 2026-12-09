local servers = {
	vtsls = {
		settings = {
			vtsls = {
				tsserver = {
					useSyntaxServer = false,

					globalPlugins = {
						{
							name = "@vue/typescript-plugin",
							location = vim.fn.stdpath("data")
								.. "/mason/packages/vue-language-server/node_modules/@vue/language-server",
							languages = { "vue" },
							configNamespace = "typescript",
						},
					},
				},
			},
			typescript = {
				inlayHints = {
					parameterNames = {
						enabled = "all",
						suppressWhenArgumentMatchesName = true,
					},
					parameterTypes = {
						enabled = true,
					},
					variableTypes = {
						enabled = true,
					},
					propertyDeclarationTypes = {
						enabled = true,
					},
					functionLikeReturnTypes = {
						enabled = true,
					},
					enumMemberValues = {
						enabled = true,
					},
				},
			},
			javascript = {
				inlayHints = {
					parameterNames = {
						enabled = "all",
						suppressWhenArgumentMatchesName = true,
					},
					parameterTypes = {
						enabled = true,
					},
					variableTypes = {
						enabled = true,
					},
					propertyDeclarationTypes = {
						enabled = true,
					},
					functionLikeReturnTypes = {
						enabled = true,
					},
					enumMemberValues = {
						enabled = true,
					},
				},
			},
		},

		filetypes = { "typescript", "javascript", "javascriptreact", "typescriptreact", "vue" },
	},
	lua_ls = {

		settings = {
			Lua = {
				completion = {
					callSnippet = "Replace",
				},
				-- You can toggle below to ignore Lua_LS's noisy `missing-fields` warnings
				-- diagnostics = { disable = { 'missing-fields' } },
			},
		},
	},
	vue_ls = {},
	gopls = {},
	rust_analyzer = {},
	tailwindcss = {
		-- not in markdown, plain js and the like
		filetypes = { "html", "css", "scss", "vue", "svelte", "astro", "javascriptreact", "typescriptreact" },
	},
	jsonls = {},
	yamlls = {},
	bashls = {},
	pyright = {
		settings = {
			python = {
				analysis = {
					autoSearchPaths = true,
					diagnosticMode = "workspace",
					useLibraryCodeForTypes = true,
					typeCheckingMode = "basic",
				},
			},
		},
	},

}

local ensure_installed = vim.tbl_keys(servers or {})
-- Formatters and linters (used by conform.nvim) install with the servers.
-- mason-tool-installer keeps only its last setup() call, so this is the one list.
vim.list_extend(ensure_installed, {
	"stylua",
	"shellcheck",
	"shfmt",
	"black",
	"isort",
	"google-java-format",
	"sql-formatter",
})

for name, opts in pairs(servers) do
	vim.lsp.config(name, opts)
	vim.lsp.enable(name)
end

require("mason-tool-installer").setup({ ensure_installed = ensure_installed })
