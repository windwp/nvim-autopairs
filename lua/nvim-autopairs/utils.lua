local M = {}
local api = vim.api
local log = require('nvim-autopairs._log')

M.key = {
    del = '<del>',
    bs = '<bs>',
    c_h = '<C-h>',
    left = '<left>',
    right = '<right>',
    join_left = '<c-g>U<left>',
    join_right = '<c-g>U<right>',
    undo_sequence = '<c-g>u',
    noundo_sequence = '<c-g>U',
    abbr = '<c-]>',
}

M.set_vchar = function(text)
    text = text:gsub('"', '\\"')
    vim.v.char = text
end

M.is_quote = function(char)
    return char == "'" or char == '"' or char == '`'
end

M.is_bracket = function(char)
    return char == '(' or char == '[' or char == '{' or char == '<'
end

M.is_close_bracket = function(char)
    return char == ')' or char == ']' or char == '}' or char == '>'
end

M.compare = function(value, text, is_regex)
    if is_regex and string.match(text, value) then
        return true
    elseif text == value then
        return true
    end
    return false
end

---a single quote right after a word char opens a string only for a prefix:
---python f'..' / b'..' or rust byte literal b'?' (not ab' or _b')
---@param line string
---@param cIndex number 1-based index of the single quote
---@return boolean
local function is_prefixed_single_quote(line, cIndex)
    local prev_char = line:sub(cIndex - 1, cIndex - 1)
    if vim.bo.filetype == 'python' then
        return prev_char:match('[frbuFRBU]') ~= nil
    end
    return vim.bo.filetype == 'rust'
        and prev_char == 'b'
        and not line:sub(cIndex - 2, cIndex - 2):match('[%w_]')
end

---check cursor is inside a quote
---@param line string
---@param pos number position in line
---@param quote_type nil|string require the enclosing quote to match this delimiter
---@return boolean
M.is_in_quotes = function(line, pos, quote_type)
    local cIndex = 0
    local enclosing_quote

    while cIndex < string.len(line) and cIndex < pos do
        cIndex = cIndex + 1
        local char = line:sub(cIndex, cIndex)
        local prev_char = line:sub(cIndex - 1, cIndex - 1)
        if enclosing_quote and char == enclosing_quote and prev_char ~= '\\' then
            enclosing_quote = nil
        elseif
            not enclosing_quote
            and M.is_quote(char)
            --a single quote with a word before is not counted unless it opens a
            -- prefixed string (python f'..', rust byte literal b'?')
            and not (
                char == "'"
                and prev_char:match('%w')
                and not is_prefixed_single_quote(line, cIndex)
            )
        then
            enclosing_quote = char
        end
    end
    return enclosing_quote ~= nil
        and (not quote_type or enclosing_quote == quote_type)
end

M.is_attached = function(bufnr)
    local _, check = pcall(api.nvim_buf_get_var, bufnr or 0, 'nvim-autopairs')
    return check == 1
end

M.set_attach = function(bufnr, value)
    api.nvim_buf_set_var(bufnr or 0, 'nvim-autopairs', value)
end

M.is_in_table = function(tbl, val)
    if tbl == nil then
        return false
    end
    for _, value in pairs(tbl) do
        if val == value then
            return true
        end
    end
    return false
end

M.check_filetype = function(tbl, filetype)
    if tbl == nil then
        return true
    end
    return M.is_in_table(tbl, filetype)
end

M.check_not_filetype = function(tbl, filetype)
    if tbl == nil then
        return true
    end
    return not M.is_in_table(tbl, filetype)
end

M.is_in_range = function(row, col, range)
    local start_row, start_col, end_row, end_col = unpack(range)

    return (row > start_row or (start_row == row and col >= start_col))
        and (row < end_row or (row == end_row and col <= end_col))
end

M.get_cursor = function(bufnr)
    local row, col = unpack(api.nvim_win_get_cursor(bufnr or 0))
    return row - 1, col
end
M.text_get_line = function(bufnr, lnum)
    return api.nvim_buf_get_lines(bufnr, lnum, lnum + 1, false)[1] or ''
end

M.text_get_current_line = function(bufnr)
    local row = unpack(api.nvim_win_get_cursor(0)) or 1
    return M.text_get_line(bufnr, row - 1)
end

M.repeat_key = function(key, num)
    local text = ''
    for _ = 1, num, 1 do
        text = text .. key
    end
    return text
end
--- cut text from position with number character
---@param line string  text
---@param col number  position of text
---@param prev_count number  number char previous
---@param next_count number number char next
---@param is_regex boolean if it is regex then will cut all
M.text_cusor_line = function(line, col, prev_count, next_count, is_regex)
    if is_regex then
        prev_count = col
        next_count = #line - col
    end
    local prev = M.text_sub_char(line, col, -prev_count)
    local next = M.text_sub_char(line, col + 1, next_count)
    return prev, next
end

M.text_sub_char = function(line, start, num)
    local finish = start
    if num < 0 then
        start = start + num + 1
    else
        finish = start + num - 1
    end

    if start + finish < 0 then
        return ''
    end
    return string.sub(line, start, finish)
end

-- P(M.text_sub_char("aa'' aaa", 3, -1))
M.insert_char = function(text)
    api.nvim_put({ text }, 'c', false, true)
end

M.feed = function(text, num)
    num = num or 1
    if num < 1 then
        num = 1
    end
    local result = ''
    for _ = 1, num, 1 do
        result = result .. text
    end
    log.debug('result' .. result)
    api.nvim_feedkeys(
        api.nvim_replace_termcodes(result, true, false, true),
        'n',
        true
    )
end

M.esc = function(cmd)
    return vim.api.nvim_replace_termcodes(cmd, true, false, true)
end

M.is_block_wise_mode = function()
    return vim.fn.visualmode() == ''
end

--- get prev_char with out key_map
M.get_prev_char = function(opt)
    return opt.line:sub(opt.col - 1, opt.col + #opt.rule.start_pair - 2)
end

--- Get inner content of nearest bash substitution or variable expansion
--- before cursor position
--- eg:
---     command substitution $(ab|c) -> ab
---     variable expansion ${ab|c|} -> ab
--- @param line string input line
--- @param pos integer cursor pos (1-based)
--- @return string | nil
M.get_shell_substitution_content_before_pos = function(line, pos)
    local i = pos
    local char, prev2

    while i > 1 do
        char = line:sub(i, i)
        if char == ')' or char == '}' then
            return nil
        end

        prev2 = line:sub(i - 1, i)
        if prev2 == '$(' or prev2 == '${' then
            return line:sub(i + 1, pos)
        end

        i = i - 1
    end
end

return M
