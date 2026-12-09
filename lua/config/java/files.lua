local utils = require "config.java.utils"
local M = {}

local kinds = {
  "class",
  "interface",
  "enum",
  "record",
  "annotation",
  "test",
}

local java_keywords = {}
for keyword in ([[abstract assert boolean break byte case catch char class const continue
default do double else enum extends final finally float for goto if implements
import instanceof int interface long native new package private protected public
return short static strictfp super switch synchronized this throw throws transient
try void volatile while true false null _]]):gmatch("%S+") do
  java_keywords[keyword] = true
end

local function valid_identifier(value)
  return value:match("^[%a_$][%w_$]*$") ~= nil and not java_keywords[value]
end

local function valid_package(value)
  if value == "" then return true end
  for segment in value:gmatch("[^.]+") do
    if not valid_identifier(segment) then return false end
  end
  return value:match("^[%w_$.]+$") ~= nil and not value:match("%.$") and not value:match("%.%.")
end

local function context()
  local root = utils.project_root()
  local current = vim.api.nvim_buf_get_name(0)
  local source_root, source_set, package_name

  if current ~= "" then
    local normalized = vim.fs.normalize(current)
    local dir = vim.fn.isdirectory(normalized) == 1 and normalized or vim.fs.dirname(normalized)
    local prefix, set, relative = dir:match("^(.*)/src/([^/]+)/java/?(.*)$")
    if prefix and (set == "main" or set == "test") then
      root = prefix
      source_set = set
      package_name = relative:gsub("/", ".")
    end
  end

  return root, source_set, package_name
end

local function directory_context(target_dir)
  target_dir = vim.fs.normalize(target_dir)
  if vim.fn.isdirectory(target_dir) ~= 1 then target_dir = vim.fs.dirname(target_dir) end

  local root, source_set, relative = target_dir:match("^(.*)/src/([^/]+)/java/?(.*)$")
  if not root or (source_set ~= "main" and source_set ~= "test") then
    return nil, nil, nil, "Select a directory inside src/main/java or src/test/java"
  end
  return root, source_set, relative:gsub("/", ".")
end

local function template(kind, name, package_name)
  local lines = {}
  if package_name ~= "" then
    lines[#lines + 1] = "package " .. package_name .. ";"
    lines[#lines + 1] = ""
  end

  if kind == "test" then
    vim.list_extend(lines, {
      "import org.junit.jupiter.api.Test;",
      "",
      "import static org.junit.jupiter.api.Assertions.*;",
      "",
      "class " .. name .. " {",
      "  @Test",
      "  void example() {",
      "    // TODO: implement test",
      "  }",
      "}",
    })
  elseif kind == "interface" then
    vim.list_extend(lines, { "public interface " .. name .. " {", "}" })
  elseif kind == "enum" then
    vim.list_extend(lines, { "public enum " .. name .. " {", "}" })
  elseif kind == "record" then
    vim.list_extend(lines, { "public record " .. name .. "() {", "}" })
  elseif kind == "annotation" then
    vim.list_extend(lines, { "public @interface " .. name .. " {", "}" })
  else
    vim.list_extend(lines, { "public class " .. name .. " {", "}" })
  end

  return lines
end

function M.create(opts)
  opts = opts or {}
  local kind = opts.kind
  local name = opts.name
  local root = opts.root
  local source_set = opts.source_set or "main"
  local package_name = opts.package_name or ""

  if not vim.tbl_contains(kinds, kind) then
    return nil, "Unsupported Java type: " .. tostring(kind)
  end
  if not name or not valid_identifier(name) then return nil, "Enter a valid Java type name" end
  if source_set ~= "main" and source_set ~= "test" then return nil, "Source set must be main or test" end
  if not valid_package(package_name) then return nil, "Enter a valid Java package name" end

  root = root or context()
  local has_build = vim.fn.filereadable(root .. "/pom.xml") == 1
  for _, marker in ipairs({ "build.gradle", "build.gradle.kts", "settings.gradle", "settings.gradle.kts" }) do
    has_build = has_build or vim.fn.filereadable(root .. "/" .. marker) == 1
  end
  if not has_build then return nil, "No Maven or Gradle project found at " .. root end

  local source_dir = root .. "/src/" .. source_set .. "/java"
  local package_path = package_name:gsub("%.", "/")
  local directory = package_path == "" and source_dir or source_dir .. "/" .. package_path
  local filepath = directory .. "/" .. name .. ".java"

  if vim.fn.filereadable(filepath) == 1 then return nil, "File already exists: " .. filepath end
  local mkdir_result = vim.fn.mkdir(directory, "p")
  if mkdir_result == 0 and vim.fn.isdirectory(directory) ~= 1 then
    return nil, "Could not create directory: " .. directory
  end

  local fd, open_err = vim.uv.fs_open(filepath, "wx", 420)
  if not fd then return nil, "Could not create file: " .. tostring(open_err) end
  local content = table.concat(template(kind, name, package_name), "\n") .. "\n"
  local _, write_err = vim.uv.fs_write(fd, content, 0)
  local _, close_err = vim.uv.fs_close(fd)
  if write_err then
    vim.uv.fs_unlink(filepath)
    return nil, "Could not write file: " .. tostring(write_err)
  end
  if close_err then return nil, "Could not close file: " .. tostring(close_err) end

  vim.cmd.edit(vim.fn.fnameescape(filepath))
  vim.notify("Created " .. filepath, vim.log.levels.INFO)
  return filepath
end

local function prompt_name(kind, source_set, package_name, root)
  local default_name = kind == "test" and "NewTest" or "New" .. kind:sub(1, 1):upper() .. kind:sub(2)
  vim.ui.input({ prompt = "Java type name: ", default = default_name }, function(name)
    if not name then return end
    local filepath, err = M.create({
      kind = kind,
      name = name,
      root = root,
      source_set = source_set,
      package_name = package_name,
    })
    if not filepath then vim.notify(err, vim.log.levels.ERROR) end
  end)
end

local function prompt_source(kind, root, inferred_source, inferred_package)
  if inferred_source then
    prompt_name(kind, kind == "test" and "test" or inferred_source, inferred_package, root)
    return
  end

  vim.ui.select({ "main", "test" }, { prompt = "Create in source set:" }, function(source_set)
    if not source_set then return end
    vim.ui.input({ prompt = "Package name (leave blank for default package): " }, function(package_name)
      if package_name == nil then return end
      prompt_name(kind, kind == "test" and "test" or source_set, package_name, root)
    end)
  end)
end

function M.create_interactive(kind, target_dir)
  local root, source_set, package_name = context()
  local function continue_with_kind(selected_kind)
    if not selected_kind then return end
    if target_dir then
      local target_root, target_source, target_package, err = directory_context(target_dir)
      if not target_root then
        vim.notify(err, vim.log.levels.WARN)
        return
      end
      prompt_name(
        selected_kind,
        selected_kind == "test" and "test" or target_source,
        target_package,
        target_root
      )
    else
      prompt_source(selected_kind, root, source_set, package_name)
    end
  end

  if not kind or kind == "" then
    vim.ui.select(kinds, { prompt = "New Java type:" }, function(selected)
      continue_with_kind(selected)
    end)
  elseif vim.tbl_contains(kinds, kind) then
    continue_with_kind(kind)
  else
    vim.notify("Choose one of: " .. table.concat(kinds, ", "), vim.log.levels.ERROR)
  end
end

return M
