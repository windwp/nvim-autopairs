local npairs = require('nvim-autopairs')

describe('disable_filetype keymaps', function()
    before_each(function()
        npairs.setup({ disable_filetype = { 'tex' } })
        vim.cmd('enew!')
    end)

    after_each(function()
        vim.cmd('bwipeout!')
        npairs.setup()
    end)

    it('removes autopairs keymaps when switching to a disabled filetype', function()
        vim.bo.filetype = 'lua'
        vim.api.nvim_exec_autocmds('BufEnter', { buffer = 0 })
        assert.are.same(
            'autopairs map key',
            vim.fn.maparg('(', 'i', false, true).desc
        )

        vim.bo.filetype = 'tex'
        vim.api.nvim_exec_autocmds('BufEnter', { buffer = 0 })
        assert.are.same('', vim.fn.maparg('(', 'i'))
    end)

    it(
        'preserves user keymaps added after switching to a disabled filetype',
        function()
            vim.bo.filetype = 'lua'
            vim.bo.filetype = 'tex'

            vim.keymap.set('i', '(', 'CUSTOM', { buffer = true })
            assert.are.same('CUSTOM', vim.fn.maparg('(', 'i'))

            vim.api.nvim_exec_autocmds('BufEnter', { buffer = 0 })
            assert.are.same('CUSTOM', vim.fn.maparg('(', 'i'))
        end
    )

    it('preserves user keymaps that overrode autopairs before switching', function()
        vim.bo.filetype = 'lua'
        vim.keymap.set('i', '(', 'CUSTOM', { buffer = true })

        vim.bo.filetype = 'tex'
        assert.are.same('CUSTOM', vim.fn.maparg('(', 'i'))
        assert.are.same('', vim.fn.maparg('[', 'i'))

        vim.api.nvim_exec_autocmds('BufEnter', { buffer = 0 })
        assert.are.same('CUSTOM', vim.fn.maparg('(', 'i'))
    end)

    it(
        're-attaches keymaps after enabled() transitions from false to true',
        function()
            local is_enabled = true
            npairs.setup({
                enabled = function()
                    return is_enabled
                end,
            })
            vim.cmd('enew!')
            vim.bo.filetype = 'lua'
            assert.are.same(
                'autopairs map key',
                vim.fn.maparg('(', 'i', false, true).desc
            )

            is_enabled = false
            vim.api.nvim_exec_autocmds('BufEnter', { buffer = 0 })
            assert.are.same('', vim.fn.maparg('(', 'i'))

            is_enabled = true
            vim.api.nvim_exec_autocmds('BufEnter', { buffer = 0 })
            assert.are.same(
                'autopairs map key',
                vim.fn.maparg('(', 'i', false, true).desc
            )
        end
    )
end)
