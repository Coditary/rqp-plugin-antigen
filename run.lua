plugin = {}

local PLUGIN_ID = "antigen"
local PLUGIN_NAME = "antigen"
local PLUGIN_VERSION = "0.1.0"
local DEFAULT_DATA_ROOT = "$HOME/.reqpack-data/antigen"
local ANTIGEN_REPO_URL = "https://github.com/zsh-users/antigen.git"

local function trim(value)
    return (tostring(value or ""):gsub("^%s+", ""):gsub("%s+$", ""))
end

local function lower(value)
    return string.lower(tostring(value or ""))
end

local function non_empty(value)
    local cleaned = trim(value)
    if cleaned == "" then
        return nil
    end
    return cleaned
end

local function shell_quote(value)
    return "'" .. tostring(value or ""):gsub("'", "'\\''") .. "'"
end

local function split_lines(value)
    local lines = {}
    for line in tostring(value or ""):gmatch("[^\r\n]+") do
        lines[#lines + 1] = line
    end
    return lines
end

local function split_tsv(line)
    local fields = {}
    for field in (tostring(line or "") .. "\t"):gmatch("(.-)\t") do
        fields[#fields + 1] = field
    end
    return fields
end

local function shallow_copy(value)
    local copy = {}
    for key, item in pairs(value or {}) do
        copy[key] = item
    end
    return copy
end

local function read_field(value, key)
    if value == nil then
        return nil
    end

    local ok, result = pcall(function()
        return value[key]
    end)
    if ok then
        return result
    end
    return nil
end

local function emit_event(context, name, payload)
    if context == nil or context.events == nil then
        return
    end

    local fn = context.events[name]
    if type(fn) == "function" then
        fn(payload)
    end
end

local function begin_step(context, label)
    if context == nil or context.tx == nil then
        return
    end

    local fn = context.tx.begin_step
    if type(fn) == "function" then
        fn(label)
    end
end

local function tx_success(context)
    if context == nil or context.tx == nil then
        return
    end

    local fn = context.tx.success
    if type(fn) == "function" then
        fn()
    end
end

local function tx_failed(context, message)
    if context == nil or context.tx == nil then
        return
    end

    local fn = context.tx.failed
    if type(fn) == "function" then
        fn(message)
    end
end

local function log_warn(context, message)
    if context == nil or context.log == nil then
        return
    end

    local fn = context.log.warn
    if type(fn) == "function" then
        fn(message)
    end
end

local function run_global(command)
    if reqpack == nil or reqpack.exec == nil or type(reqpack.exec.run) ~= "function" then
        return {
            success = false,
            stdout = "",
            stderr = "reqpack.exec.run unavailable",
        }
    end

    return reqpack.exec.run(command)
end

local function exec_run(context, command)
    if context ~= nil and context.exec ~= nil and type(context.exec.run) == "function" then
        return context.exec.run(command)
    end
    return run_global(command)
end

local function command_exists(context, binary)
    local result = exec_run(context, "command -v " .. shell_quote(binary) .. " >/dev/null 2>&1")
    return result ~= nil and result.success == true
end

local function sequence_values(value)
    if type(value) ~= "table" and type(value) ~= "userdata" then
        return {}
    end

    local items = {}
    local ok = pcall(function()
        for _, item in ipairs(value) do
            items[#items + 1] = item
        end
    end)
    if not ok then
        return {}
    end
    return items
end

local function object_flags(value)
    local raw = read_field(value, "flags")
    if type(raw) ~= "table" and type(raw) ~= "userdata" then
        return {}
    end

    local flags = {}
    local ok = pcall(function()
        for _, item in ipairs(raw) do
            local cleaned = trim(item)
            if cleaned ~= "" then
                flags[#flags + 1] = cleaned
            end
        end
    end)
    if not ok then
        return {}
    end
    return flags
end

local function collect_flags(context, packages)
    local result = {}
    local seen = {}

    local function add_from(object)
        for _, flag in ipairs(object_flags(object)) do
            if not seen[flag] then
                seen[flag] = true
                result[#result + 1] = flag
            end
        end
    end

    add_from(context)
    add_from(read_field(context, "request"))
    for _, pkg in ipairs(packages or {}) do
        add_from(pkg)
    end
    return result
end

local function flag_value(flags, key)
    local prefix = lower(trim(key)) .. "="
    for _, flag in ipairs(flags or {}) do
        local cleaned = trim(flag)
        if lower(cleaned):sub(1, #prefix) == prefix then
            return trim(cleaned:sub(#prefix + 1))
        end
    end
    return nil
end

local function join_path(...)
    local parts = {}
    for index = 1, select("#", ...) do
        local part = trim(select(index, ...) or "")
        if part ~= "" then
            if #parts == 0 then
                parts[#parts + 1] = part:gsub("[/\\]+$", "")
            else
                parts[#parts + 1] = part:gsub("^[/\\]+", ""):gsub("[/\\]+$", "")
            end
        end
    end
    if #parts == 0 then
        return "."
    end
    return table.concat(parts, "/")
end

local function sort_items(items)
    table.sort(items, function(left, right)
        return trim(left.packageId or left.name or "") < trim(right.packageId or right.name or "")
    end)
    return items
end

local function sort_entries(entries)
    table.sort(entries, function(left, right)
        return trim(left.bundleKey or "") < trim(right.bundleKey or "")
    end)
    return entries
end

local function package_action(pkg)
    local action = read_field(pkg, "action")
    if type(action) == "number" then
        return ""
    end
    return lower(action or "")
end

local function package_error(context, message, unavailable_payload)
    if unavailable_payload ~= nil then
        emit_event(context, "unavailable", unavailable_payload)
    end
    tx_failed(context, message)
    return false, message
end

local function build_env(context, packages)
    local flags = collect_flags(context, packages)
    local root = non_empty(flag_value(flags, "data-root")) or DEFAULT_DATA_ROOT
    return {
        flags = flags,
        root = root,
        antigenDir = join_path(root, "antigen"),
        bundlesDir = join_path(root, "bundles"),
        stateDir = join_path(root, "state"),
        stateFile = join_path(root, "state", "bundles.tsv"),
    }
end

local function ensure_base_dirs(context, env)
    local result = exec_run(
        context,
        "mkdir -p " .. shell_quote(env.root) .. " " .. shell_quote(env.bundlesDir) .. " " .. shell_quote(env.stateDir)
    )
    if result == nil or result.success ~= true then
        return false, trim((result and result.stderr) or "failed to create antigen directories")
    end
    return true
end

local function ensure_antigen_repo(context, env)
    local exists = exec_run(context, "test -d " .. shell_quote(join_path(env.antigenDir, ".git")))
    if exists ~= nil and exists.success == true then
        return true
    end

    local ok, err = ensure_base_dirs(context, env)
    if not ok then
        return false, err
    end

    local clone = exec_run(
        context,
        "git clone --depth 1 " .. shell_quote(ANTIGEN_REPO_URL) .. " " .. shell_quote(env.antigenDir)
    )
    if clone == nil or clone.success ~= true then
        return false, trim((clone and clone.stderr) or "failed to clone antigen")
    end
    return true
end

local function parse_state(stdout)
    local entries = {}
    for _, line in ipairs(split_lines(stdout)) do
        local fields = split_tsv(line)
        local bundle_key = non_empty(fields[1])
        local source_url = non_empty(fields[2])
        local requested_ref = non_empty(fields[3])
        local install_dir = non_empty(fields[4])
        if bundle_key ~= nil and source_url ~= nil and install_dir ~= nil then
            entries[#entries + 1] = {
                bundleKey = bundle_key,
                sourceUrl = source_url,
                requestedRef = requested_ref,
                installDir = install_dir,
            }
        end
    end
    return entries
end

local function read_state(context, env)
    local result = exec_run(context, "cat " .. shell_quote(env.stateFile))
    if result == nil or result.success ~= true then
        return {}
    end
    return parse_state(result.stdout)
end

local function serialize_state(entries)
    local lines = {}
    for _, entry in ipairs(sort_entries(entries or {})) do
        lines[#lines + 1] = table.concat({
            trim(entry.bundleKey or ""),
            trim(entry.sourceUrl or ""),
            trim(entry.requestedRef or ""),
            trim(entry.installDir or ""),
        }, "\t")
    end

    if #lines == 0 then
        return ""
    end
    return table.concat(lines, "\n") .. "\n"
end

local function write_state(context, env, entries)
    local ok, err = ensure_base_dirs(context, env)
    if not ok then
        return false, err
    end

    local content = serialize_state(entries)
    local result = exec_run(
        context,
        "printf %s " .. shell_quote(content) .. " > " .. shell_quote(env.stateFile)
    )
    if result == nil or result.success ~= true then
        return false, trim((result and result.stderr) or "failed to write antigen state")
    end
    return true
end

local function looks_like_git_url(value)
    local text = trim(value)
    return text:match("^https?://") ~= nil
        or text:match("^ssh://") ~= nil
        or text:match("^git@") ~= nil
end

local function looks_like_bundle_ref(value)
    local text = trim(value)
    return text:match("^[^%s/]+/[^%s/]+$") ~= nil
end

local function derive_bundle_key_from_url(url)
    local cleaned = trim(url)
    local owner, repo = cleaned:match("github%.com[:/]([^/]+)/([^/%?]+)")
    if owner ~= nil and repo ~= nil then
        repo = repo:gsub("%.git$", "")
        return owner .. "/" .. repo
    end

    local tail = cleaned:match("/([^/]+)$") or cleaned:match(":([^/:]+)$")
    tail = trim(tail or "")
    if tail == "" then
        return nil
    end
    return tail:gsub("%.git$", "")
end

local function sanitize_bundle_dir_name(value)
    local text = trim(value)
    text = text:gsub("/", "__")
    text = text:gsub("[^A-Za-z0-9._%-]", "-")
    if text == "" then
        text = "bundle"
    end
    return text
end

local function request_ref(pkg)
    local version = non_empty(read_field(pkg, "version"))
    if version ~= nil and lower(version) ~= "latest" then
        return version
    end

    return non_empty(flag_value(object_flags(pkg), "branch"))
end

local function normalize_package(pkg, env)
    local raw_name = trim(read_field(pkg, "name") or "")
    if raw_name == "" then
        return nil
    end

    local source_url
    local bundle_key
    if looks_like_bundle_ref(raw_name) then
        bundle_key = raw_name
        source_url = "https://github.com/" .. raw_name .. ".git"
    elseif looks_like_git_url(raw_name) then
        source_url = raw_name
        bundle_key = derive_bundle_key_from_url(raw_name) or raw_name
    else
        return nil
    end

    local requested_ref = request_ref(pkg)
    local dir_name = sanitize_bundle_dir_name(bundle_key)

    return {
        rawName = raw_name,
        bundleKey = bundle_key,
        sourceUrl = source_url,
        requestedRef = requested_ref,
        installDir = join_path(env.bundlesDir, dir_name),
        dirName = dir_name,
    }
end

local function build_package_id(name, version)
    local key = sanitize_bundle_dir_name(name)
    local suffix = non_empty(version) or "unknown"
    return PLUGIN_ID .. "/" .. key .. "/" .. suffix
end

local function find_entry(entries, query)
    local wanted = lower(trim(query or ""))
    if wanted == "" then
        return nil
    end

    for _, entry in ipairs(entries or {}) do
        local install_tail = lower(trim(entry.installDir or ""):match("([^/]+)$") or "")
        if lower(entry.bundleKey or "") == wanted
            or lower(entry.sourceUrl or "") == wanted
            or install_tail == wanted
        then
            return entry
        end
    end
    return nil
end

local function remove_entry(entries, bundle_key)
    local filtered = {}
    for _, entry in ipairs(entries or {}) do
        if trim(entry.bundleKey or "") ~= trim(bundle_key or "") then
            filtered[#filtered + 1] = entry
        end
    end
    return filtered
end

local function upsert_entry(entries, new_entry)
    local filtered = remove_entry(entries, new_entry.bundleKey)
    filtered[#filtered + 1] = shallow_copy(new_entry)
    return sort_entries(filtered)
end

local function read_single_line(context, command)
    local result = exec_run(context, command)
    if result == nil or result.success ~= true then
        return nil
    end

    for _, line in ipairs(split_lines(result.stdout)) do
        local cleaned = trim(line)
        if cleaned ~= "" then
            return cleaned
        end
    end
    return nil
end

local function git_head(context, install_dir)
    return read_single_line(context, "git -C " .. shell_quote(install_dir) .. " rev-parse HEAD")
end

local function git_default_branch(context, install_dir)
    local ref = read_single_line(context, "git -C " .. shell_quote(install_dir) .. " symbolic-ref refs/remotes/origin/HEAD")
    if ref == nil then
        return nil
    end
    return non_empty(ref:match("refs/remotes/origin/(.+)$"))
end

local function make_item(context, env, entry, extra)
    extra = shallow_copy(extra)
    extra.sourceUrl = entry.sourceUrl
    extra.installDir = entry.installDir
    extra.dataRoot = env.root
    if entry.requestedRef ~= nil then
        extra.requestedRef = entry.requestedRef
    end

    local head = extra.currentHead or git_head(context, entry.installDir)
    if head ~= nil then
        extra.currentHead = head
    end

    local version = head or entry.requestedRef
    local item = {
        name = entry.bundleKey,
        packageId = build_package_id(entry.bundleKey, version),
        version = version,
        installed = extra.installed ~= false,
        status = extra.installed == false and "available" or "installed",
        summary = "Antigen bundle",
        description = "Antigen zsh bundle clone",
        packageType = "bundle",
        type = "package",
        extraFields = next(extra) ~= nil and extra or nil,
    }
    return item
end

local function collect_packages_argument(packages)
    return sequence_values(packages)
end

local function query_name_from_context(context, fallback)
    local request = read_field(context, "request") or {}
    return non_empty(fallback)
        or non_empty(read_field(context, "name"))
        or non_empty(read_field(context, "prompt"))
        or non_empty(read_field(context, "package"))
        or non_empty(read_field(context, "query"))
        or non_empty(read_field(context, "packageName"))
        or non_empty(read_field(request, "name"))
        or non_empty(read_field(request, "prompt"))
        or non_empty(read_field(request, "package"))
        or non_empty(read_field(request, "query"))
        or non_empty(read_field(request, "packageName"))
end

local function ensure_supported_tools(context)
    if not command_exists(context, "git") then
        return false, "git is required for antigen plugin operations"
    end
    return true
end

function plugin.getName()
    return PLUGIN_NAME
end

function plugin.getVersion()
    return PLUGIN_VERSION
end

function plugin.getRequirements()
    return {}
end

function plugin.getCategories()
    return { "shell", "zsh", "plugin-manager" }
end

function plugin.getMissingPackages(context)
    local missing = {}
    if not command_exists(context, "git") then
        missing[#missing + 1] = "git"
    end
    return missing
end

function plugin.install(context, packages)
    packages = collect_packages_argument(packages)
    begin_step(context, "Installing Antigen bundles")

    local ok, err = ensure_supported_tools(context)
    if not ok then
        return package_error(context, err, { reason = "git-not-installed" })
    end

    if #packages == 0 then
        return package_error(context, "No Antigen bundles requested", { reason = "missing-package-name" })
    end

    local env = build_env(context, packages)
    ok, err = ensure_antigen_repo(context, env)
    if not ok then
        return package_error(context, err, { reason = "antigen-bootstrap-failed" })
    end

    local entries = read_state(context, env)
    local results = {}

    for _, pkg in ipairs(packages) do
        if package_action(pkg) ~= "" and package_action(pkg) ~= "install" then
            goto continue
        end

        local spec = normalize_package(pkg, env)
        if spec == nil then
            return package_error(context, "Unsupported Antigen bundle reference: " .. trim(read_field(pkg, "name") or ""), {
                name = trim(read_field(pkg, "name") or ""),
                reason = "unsupported-bundle-ref",
            })
        end

        local clone_command = "git clone --depth 1 "
        if spec.requestedRef ~= nil then
            clone_command = clone_command .. "--branch " .. shell_quote(spec.requestedRef) .. " "
        end
        clone_command = clone_command .. shell_quote(spec.sourceUrl) .. " " .. shell_quote(spec.installDir)

        local clone = exec_run(context, clone_command)
        if clone == nil or clone.success ~= true then
            return package_error(context, trim((clone and clone.stderr) or ("failed to install " .. spec.bundleKey)), {
                name = spec.bundleKey,
                reason = "install-failed",
            })
        end

        local entry = {
            bundleKey = spec.bundleKey,
            sourceUrl = spec.sourceUrl,
            requestedRef = spec.requestedRef,
            installDir = spec.installDir,
        }

        entries = upsert_entry(entries, entry)
        local head = git_head(context, spec.installDir)
        results[#results + 1] = make_item(context, env, entry, { currentHead = head, installed = true })

        ::continue::
    end

    ok, err = write_state(context, env, entries)
    if not ok then
        return package_error(context, err, { reason = "state-write-failed" })
    end

    results = sort_items(results)
    emit_event(context, "installed", results)
    tx_success(context)
    return true
end

function plugin.installLocal(context, path)
    begin_step(context, "Installing local Antigen bundle")
    local cleaned_path = trim(path or read_field(read_field(context, "request") or {}, "localPath") or "")
    return package_error(
        context,
        "installLocal is not supported for antigen; use published git bundle references",
        { path = cleaned_path, reason = "local-install-unsupported" }
    )
end

function plugin.remove(context, packages)
    packages = collect_packages_argument(packages)
    begin_step(context, "Removing Antigen bundles")

    local ok, err = ensure_supported_tools(context)
    if not ok then
        return package_error(context, err, { reason = "git-not-installed" })
    end

    local env = build_env(context, packages)
    local entries = read_state(context, env)
    local results = {}

    for _, pkg in ipairs(packages) do
        if package_action(pkg) ~= "" and package_action(pkg) ~= "remove" and package_action(pkg) ~= "delete" then
            goto continue
        end

        local name = trim(read_field(pkg, "name") or "")
        local entry = find_entry(entries, name)
        if entry == nil then
            return package_error(context, "Antigen bundle not installed: " .. name, { name = name, reason = "not-found" })
        end

        local result = exec_run(context, "rm -rf " .. shell_quote(entry.installDir))
        if result == nil or result.success ~= true then
            return package_error(context, trim((result and result.stderr) or ("failed to remove " .. entry.bundleKey)), {
                name = entry.bundleKey,
                reason = "remove-failed",
            })
        end

        entries = remove_entry(entries, entry.bundleKey)
        results[#results + 1] = make_item(context, env, entry, { installed = false })

        ::continue::
    end

    ok, err = write_state(context, env, entries)
    if not ok then
        return package_error(context, err, { reason = "state-write-failed" })
    end

    results = sort_items(results)
    emit_event(context, "deleted", results)
    tx_success(context)
    return true
end

function plugin.update(context, packages)
    packages = collect_packages_argument(packages)
    begin_step(context, "Updating Antigen bundles")

    local ok, err = ensure_supported_tools(context)
    if not ok then
        return package_error(context, err, { reason = "git-not-installed" })
    end

    local env = build_env(context, packages)
    ok, err = ensure_antigen_repo(context, env)
    if not ok then
        return package_error(context, err, { reason = "antigen-bootstrap-failed" })
    end

    local entries = read_state(context, env)
    local targets = {}
    if #packages == 0 then
        targets = entries
    else
        for _, pkg in ipairs(packages) do
            if package_action(pkg) ~= "" and package_action(pkg) ~= "update" and package_action(pkg) ~= "install" then
                goto continue
            end

            local name = trim(read_field(pkg, "name") or "")
            local entry = find_entry(entries, name)
            if entry == nil then
                return package_error(context, "Antigen bundle not installed: " .. name, { name = name, reason = "not-found" })
            end
            targets[#targets + 1] = entry

            ::continue::
        end
    end

    local results = {}
    for _, entry in ipairs(targets) do
        local pull = exec_run(context, "git -C " .. shell_quote(entry.installDir) .. " pull --ff-only")
        if pull == nil or pull.success ~= true then
            return package_error(context, trim((pull and pull.stderr) or ("failed to update " .. entry.bundleKey)), {
                name = entry.bundleKey,
                reason = "update-failed",
            })
        end

        results[#results + 1] = make_item(context, env, entry, { currentHead = git_head(context, entry.installDir), installed = true })
    end

    results = sort_items(results)
    emit_event(context, "updated", results)
    tx_success(context)
    return true
end

function plugin.list(context)
    begin_step(context, "Listing Antigen bundles")

    local env = build_env(context, {})
    local entries = read_state(context, env)
    local items = {}
    for _, entry in ipairs(entries) do
        items[#items + 1] = make_item(context, env, entry, { installed = true })
    end

    items = sort_items(items)
    emit_event(context, "listed", items)
    return items
end

function plugin.outdated(context)
    begin_step(context, "Checking outdated Antigen bundles")

    local ok, err = ensure_supported_tools(context)
    if not ok then
        return package_error(context, err, { reason = "git-not-installed" })
    end

    local env = build_env(context, {})
    local entries = read_state(context, env)
    local items = {}

    for _, entry in ipairs(entries) do
        local head = git_head(context, entry.installDir)
        local upstream_ref = read_single_line(
            context,
            "git -C " .. shell_quote(entry.installDir) .. " rev-parse --abbrev-ref --symbolic-full-name '@{upstream}'"
        )
        if upstream_ref == nil then
            log_warn(context, "antigen bundle has no upstream ref: " .. tostring(entry.bundleKey))
            goto continue
        end

        exec_run(context, "git -C " .. shell_quote(entry.installDir) .. " remote update --prune --dry-run")
        local upstream_head = read_single_line(context, "git -C " .. shell_quote(entry.installDir) .. " rev-parse '@{upstream}'")
        if head ~= nil and upstream_head ~= nil and head ~= upstream_head then
            local item = make_item(context, env, entry, {
                currentHead = head,
                latestHead = upstream_head,
                upstreamRef = upstream_ref,
                installed = true,
            })
            item.latestVersion = upstream_head
            items[#items + 1] = item
        end

        ::continue::
    end

    items = sort_items(items)
    emit_event(context, "outdated", items)
    return items
end

function plugin.search(context, prompt)
    begin_step(context, "Searching Antigen bundles")

    local env = build_env(context, {})
    local query = query_name_from_context(context, prompt) or ""
    local entries = read_state(context, env)
    local items = {}
    local seen = {}

    local function add_item(item)
        local key = trim(item.name or "") .. "|" .. trim(read_field(item.extraFields or {}, "sourceUrl") or "")
        if seen[key] then
            return
        end
        seen[key] = true
        items[#items + 1] = item
    end

    if looks_like_bundle_ref(query) or looks_like_git_url(query) then
        local spec = normalize_package({ name = query }, env)
        if spec ~= nil then
            add_item(make_item(context, env, spec, { installed = false }))
        end
    end

    local wanted = lower(query)
    for _, entry in ipairs(entries) do
        if wanted == ""
            or lower(entry.bundleKey or ""):find(wanted, 1, true) ~= nil
            or lower(entry.sourceUrl or ""):find(wanted, 1, true) ~= nil
        then
            add_item(make_item(context, env, entry, { installed = true }))
        end
    end

    items = sort_items(items)
    emit_event(context, "searched", items)
    return items
end

function plugin.info(context, name)
    begin_step(context, "Inspecting Antigen bundle")

    local env = build_env(context, {})
    local query = query_name_from_context(context, name)
    if query == nil then
        local request = read_field(context, "request")
        if type(request) == "table" or type(request) == "userdata" then
            local packages = sequence_values(read_field(request, "packages"))
            if #packages > 0 then
                query = non_empty(read_field(packages[1], "name"))
            end
        end
    end
    if query == nil then
        return package_error(context, "Missing Antigen bundle name", { reason = "missing-package-name" })
    end

    local entries = read_state(context, env)
    local entry = find_entry(entries, query)
    if entry ~= nil then
        local item = make_item(context, env, entry, {
            installed = true,
            defaultBranch = git_default_branch(context, entry.installDir),
        })
        emit_event(context, "informed", item)
        return item
    end

    if looks_like_bundle_ref(query) or looks_like_git_url(query) then
        local spec = normalize_package({ name = query }, env)
        if spec ~= nil then
            local item = make_item(context, env, spec, { installed = false })
            emit_event(context, "informed", item)
            return item
        end
    end

    emit_event(context, "unavailable", { name = query, reason = "not-found" })
    tx_failed(context, "Antigen bundle not found: " .. query)
    return nil
end

function plugin.resolvePackage(context, package)
    local env = build_env(context, { package })
    local spec = normalize_package(package, env)
    if spec == nil then
        return nil
    end

    local resolved = shallow_copy(package)
    resolved.name = spec.bundleKey
    resolved.version = spec.requestedRef
    resolved.packageId = build_package_id(spec.bundleKey, spec.requestedRef)
    resolved.packageType = "bundle"
    resolved.type = "package"
    return resolved
end

function plugin.init()
    return command_exists(nil, "git")
end

function plugin.shutdown()
    return true
end

function plugin.getSecurityMetadata()
    return {
        role = "package-manager",
        capabilities = { "exec", "network" },
        ecosystemScopes = { "zsh", "zsh-plugins", "antigen" },
        writeScopes = {
            { kind = "user-home-subpath", value = ".reqpack-data/antigen" },
        },
        privilegeLevel = "user",
        purlType = "generic",
    }
end

return plugin
