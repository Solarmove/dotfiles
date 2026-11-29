local M = { enabled = true, delay = 800 }
local saving = false
local errors = {}

function M.save_all()
	if not M.enabled or saving then
		return
	end
	saving = true
	for _, buf in ipairs(vim.api.nvim_list_bufs()) do
		if vim.api.nvim_buf_is_loaded(buf) then
			local options = vim.bo[buf]
			local name = vim.api.nvim_buf_get_name(buf)
			if
				options.modified
				and options.modifiable
				and not options.readonly
				and options.buftype == ""
				and name ~= ""
				and not name:match("^%a[%w+.-]*://")
			then
				local ok, err = pcall(vim.api.nvim_buf_call, buf, function()
					vim.cmd("silent update")
				end)
				if ok then
					errors[buf] = nil
				elseif errors[buf] ~= tostring(err) then
					errors[buf] = tostring(err)
					vim.notify("Автосохранение: " .. name .. "\n" .. tostring(err), vim.log.levels.WARN)
				end
			end
		end
	end
	saving = false
end

function M.setup()
	local group = vim.api.nvim_create_augroup("CraftzdogAutoSave", { clear = true })
	vim.api.nvim_create_autocmd("ModeChanged", {
		group = group,
		pattern = { "i*:n", "R*:n" },
		callback = function()
			if not M.enabled or saving then
				return
			end
			-- Let the mode switch finish before save hooks format any buffers.
			vim.schedule(function()
				-- Fast Esc/i sequences must not format text after typing resumes.
				if vim.api.nvim_get_mode().mode == "n" then
					M.save_all()
				end
			end)
		end,
	})
	-- Edits made in Normal mode (dd, x, p, u...) never pass through Insert, so
	-- ModeChanged alone misses them. Debounce: every change restarts the timer
	-- and the save runs M.delay ms after the last one, only while in Normal mode
	-- (Insert-mode saves stay tied to leaving Insert, so typing is never formatted).
	local timer = vim.uv.new_timer()
	vim.api.nvim_create_autocmd("TextChanged", {
		group = group,
		callback = function()
			if not M.enabled then
				return
			end
			timer:stop()
			timer:start(
				M.delay,
				0,
				vim.schedule_wrap(function()
					if M.enabled and vim.api.nvim_get_mode().mode == "n" then
						M.save_all()
					end
				end)
			)
		end,
	})
	vim.api.nvim_create_user_command("AutoSaveToggle", function()
		M.enabled = not M.enabled
		vim.notify(
			"Автосохранение: "
				.. (M.enabled and "при выходе из Insert и правках в Normal" or "выключено")
		)
	end, { force = true, desc = "Toggle autosave (leaving Insert/Replace, and edits made in Normal mode)" })
end

return M
