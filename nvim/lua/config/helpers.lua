local M = {}

function M.has_project_files(files, root_dir)
	root_dir = root_dir or vim.fn.getcwd()
	for _, file in ipairs(files) do
		if file:match("%*") then
			local glob_files = vim.fn.glob(root_dir .. "/" .. file, 0, 1)
			if #glob_files > 0 then
				return true
			end
		else
			if vim.fn.filereadable(root_dir .. "/" .. file) == 1 then
				return true
			end
		end
	end
	return false
end

-- Nearest directory containing one of `files`, from `dir` upwards (below $HOME)
function M.find_project_dir(files, dir)
	if M.has_project_files(files, dir) then
		return dir
	end
	for parent in vim.fs.parents(dir) do
		if parent == vim.env.HOME then
			break
		end
		if M.has_project_files(files, parent) then
			return parent
		end
	end
end

M.project_files = {
	cdk = { "cdk.json" },
	eslint = { "eslint.config.*", ".eslintrc", ".eslintrc.*" },
	prettier = { ".prettierrc", ".prettierrc.*", "prettier.config.*" },
	python = { "pyproject.toml", "setup.py", "setup.cfg", "requirements.txt", ".python-version" },
	terraform = { "*.tf", "*.tfvars" },
}

return M
