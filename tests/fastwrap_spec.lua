-- local npairs = require('nvim-autopairs')

-- _G.npairs = npairs

-- npairs.setup({
--     enable_afterquote = true,
--     fast_wrap = true,
-- })
-- local data = {
--     {
--         only = true,
--         name = 'move end wise after quote ',
--         filepath = './tests/endwise/init.lua',
--         filetype = 'lua',
--         linenr = 5,
--         key = [[<M-e>]],
--         before = [[const abc=(|"test",data ]],
--         after = [[const abc=(|"test"),data ]],
--     },
--     {
--         name = 'move end wise after quote ',
--         filepath = './tests/endwise/init.lua',
--         filetype = 'lua',
--         linenr = 5,
--         key = [[<M-e>]],
--         before = [[const abc=(|"test"),data ]],
--         after = [[const abc=(|"test",data) ]],
--     },
--     {
--         name = 'move end wise after quote ',
--         filepath = './tests/endwise/init.lua',
--         filetype = 'lua',
--         linenr = 5,
--         key = [[<M-e>]],
--         before = [[const abc=(|"test",data),dadas ]],
--         after = [[const abc=(|"test",data,dadas) ]],
--     },
--     {
--         name = 'move end wise after quote ',
--         filepath = './tests/endwise/init.lua',
--         filetype = 'lua',
--         linenr = 5,
--         key = [[<M-e>]],
--         before = [[Plug {(|'dsfdsa',)  on = 'aaa'}  ]],
--         after = [[Plug {('dsfdsa',  on = 'aaa')}  ]],
--     },
-- }

-- local run_data = _G.Test_filter(data)

-- describe('[endwise tag]', function()
--     _G.Test_withfile(run_data, {})
-- end)

local Rule = require('nvim-autopairs.rule')
local fastwrap = require('nvim-autopairs.fastwrap')
local npairs = require('nvim-autopairs')

describe('fast wrap', function()
    before_each(function()
        vim.cmd('enew!')
        vim.bo.filetype = 'markdown'
        npairs.setup({
            fast_wrap = {
                chars = { '*', '**', '__', '(' },
                cursor_pos_before = false,
            },
        })
        npairs.add_rules({
            Rule('*', '*', 'markdown'),
            Rule('**', '**', 'markdown'),
            Rule('__', '__', 'markdown'),
        })
    end)

    after_each(function()
        vim.cmd('bwipeout!')
        npairs.setup()
    end)

    local function wrap(line, col, expected)
        vim.api.nvim_set_current_line(line)
        vim.api.nvim_win_set_cursor(0, { 1, col })
        fastwrap.show()
        vim.wait(500, function()
            return vim.api.nvim_get_current_line() == expected
        end)
        assert.are.equal(expected, vim.api.nvim_get_current_line())
    end

    it('prefers the longest configured opening pair', function()
        wrap('**word', 2, '**word**')
    end)

    it('moves the entire closing pair when already present', function()
        wrap('____word', 2, '__word__')
    end)

    it('places the cursor after both closing markers', function()
        vim.api.nvim_set_current_line('**word!')
        vim.api.nvim_win_set_cursor(0, { 1, 2 })
        fastwrap.move_bracket('**word!', 6, '**', true)
        assert.are.same({ 1, 8 }, vim.api.nvim_win_get_cursor(0))
    end)

    it('still matches a single marker', function()
        wrap('*word', 1, '*word*')
    end)

    it('moves a single closing bracket', function()
        wrap('()word', 1, '(word)')
    end)
end)
