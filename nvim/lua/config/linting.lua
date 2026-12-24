local helpers = require("config.helpers")

-- Linting
require("lint").linters_by_ft = {
	javascript = { "eslint" },
	typescript = { "eslint" },
	typescriptreact = { "eslint" },
	javascriptreact = { "eslint" },
	python = { "ruff" },
	go = { "golangcilint" },
	terraform = { "tflint", "trivy" },
}

-- nvim-lint's trivy parser does not know CRITICAL and would show it as a warning
local trivy = require("lint").linters.trivy
local parse_trivy = trivy.parser
trivy.parser = function(output, bufnr)
	return parse_trivy((output:gsub('("Severity":%s*)"CRITICAL"', '%1"HIGH"')), bufnr)
end

local eslint_filetypes = {
	javascript = true,
	javascriptreact = true,
	typescript = true,
	typescriptreact = true,
}

-- Directory of the ESLint config that applies to the buffer, if there is one
local function eslint_dir(bufnr)
	if eslint_filetypes[vim.bo[bufnr].filetype] then
		local dir = vim.fs.dirname(vim.api.nvim_buf_get_name(bufnr))
		return helpers.find_project_dir(helpers.project_files.eslint, dir)
	end
end

-- Lint trigger
vim.api.nvim_create_autocmd({ "BufWritePost", "BufEnter", "InsertLeave" }, {
	callback = function()
		local filetype = vim.bo.filetype
		if eslint_filetypes[filetype] then
			local dir = eslint_dir(0)
			if dir then
				require("lint").try_lint(nil, { cwd = dir })
			end
		elseif filetype ~= "rust" then
			require("lint").try_lint()
		end
	end,
})

-- Formatter condition: the file is inside a project containing one of `files`
local function in_project_with(files)
	return function(_, ctx)
		return helpers.find_project_dir(files, ctx.dirname) ~= nil
	end
end

-- Formatting
require("conform").setup({
	formatters_by_ft = {
		javascript = { "prettier" },
		typescript = { "prettier" },
		typescriptreact = { "prettier" },
		javascriptreact = { "prettier" },
		css = { "prettier" },
		html = { "prettier" },
		json = { "prettier" },
		markdown = { "prettier" },
		python = { "ruff_fix", "ruff_format" },
		lua = { "stylua" },
		go = { "gofumpt", "goimports" },
		rust = { "rustfmt" },
		proto = { "buf" },
		terraform = { "terraform_fmt" },
		tf = { "terraform_fmt" },
		hcl = { "terraform_fmt" },
		["terraform-vars"] = { "terraform_fmt" },
	},
	format_on_save = { timeout_ms = 3000, lsp_format = "fallback" },
	-- ESLint auto-fix. conform drops the result if the buffer changed while eslint_d was running.
	format_after_save = function(bufnr)
		if eslint_dir(bufnr) then
			return { formatters = { "eslint_d" }, lsp_format = "never" }
		end
	end,
	formatters = {
		prettier = {
			condition = function(_, ctx)
				if vim.bo[ctx.buf].filetype == "markdown" then
					return true
				end
				return helpers.find_project_dir(helpers.project_files.prettier, ctx.dirname) ~= nil
					or helpers.find_project_dir(helpers.project_files.cdk, ctx.dirname) ~= nil
			end,
			prepend_args = function(_, ctx)
				local plugin = "prettier-plugin-tailwindcss"
				local installed = vim.fs.find("node_modules/" .. plugin, { path = ctx.dirname, upward = true })[1]
				if installed and helpers.find_project_dir({ "tailwind.config.*" }, ctx.dirname) then
					return { "--plugin", plugin }
				end
				return {}
			end,
		},
		ruff_fix = { condition = in_project_with(helpers.project_files.python) },
		ruff_format = { condition = in_project_with(helpers.project_files.python) },
		terraform_fmt = { condition = in_project_with(helpers.project_files.terraform) },
	},
})
