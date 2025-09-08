local is_enabled = true

if is_enabled then
    core.is_protected = function(pos, name)
        return true
    end
end
