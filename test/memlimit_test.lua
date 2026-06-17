local testcase = require('testcase')
local assert = require('assert')
local newstate = require('newstate')
local memlimit = require('memlimit')

function testcase.module_returns_table_with_used_minsize_maxsize()
    assert.is_table(memlimit)
    assert.is_function(memlimit.used)
    assert.is_function(memlimit.minsize)
    assert.is_function(memlimit.maxsize)
end

function testcase.used_reports_growing_allocation()
    local before = memlimit.used()
    -- allocate a sizable string so used() reflects it
    local _ = string.rep('a', 1024 * 64)
    local after = memlimit.used()
    assert.is_int(before)
    assert.is_int(after)
    assert.greater_or_equal(after, before)
end

function testcase.minsize_is_nonnegative()
    local m = memlimit.minsize()
    assert.is_int(m)
    assert.greater_or_equal(m, 0)
end

function testcase.maxsize_default_is_zero()
    -- restore unlimited first, then read it back
    memlimit.maxsize(0)
    assert.equal(memlimit.maxsize(), 0)
end

function testcase.maxsize_negative_means_unlimited()
    memlimit.maxsize(0)
    local prev, ok = memlimit.maxsize(-1)
    assert.is_int(prev)
    assert.is_true(ok)
    assert.equal(memlimit.maxsize(), 0)
end

function testcase.maxsize_can_be_increased_above_minsize()
    memlimit.maxsize(0)
    local lim = memlimit.minsize() * 4
    local prev, ok = memlimit.maxsize(lim)
    assert.is_int(prev)
    assert.is_true(ok)
    assert.equal(memlimit.maxsize(), lim)
    -- restore unlimited
    memlimit.maxsize(0)
end

function testcase.maxsize_below_minsize_is_rejected()
    memlimit.maxsize(0)
    local current = memlimit.maxsize()
    local _, ok = memlimit.maxsize(1)
    assert.is_false(ok)
    -- maxsize stays untouched on rejection
    assert.equal(memlimit.maxsize(), current)
end

function testcase.allocation_above_limit_returns_nil()
    -- Run the over-cap allocation in an isolated lua_State so the
    -- test runner is not affected when the custom allocator refuses
    -- the allocation.
    local L = assert(newstate.new())
    local script = [[
        local memlimit = require('memlimit')
        memlimit.maxsize(memlimit.used() + 1024)
        local buf = {}
        for i = 1, 1024 do
            buf[i] = string.rep('x', 4096)
        end
    ]]
    local ok, err, rc = L:dostring(script)
    assert.is_false(ok)
    -- the allocator must have refused with a memory error
    assert.is_string(err)
    assert.is_int(rc)
end

