-- Same heuristic as lazygit: the base is the closest merge-base with a main branch;
-- the parent is the newest other local branch tip between base and HEAD (a stack), else the base itself.
local MAIN_BRANCHES = { "main", "master" }

local function git(args)
  local r = vim.system(vim.list_extend({ "git" }, args), { text = true }):wait()
  if r.code ~= 0 then return nil, vim.trim(r.stderr) end
  return vim.trim(r.stdout)
end

-- Returns the rev to diff against and a label for it, or nil and an error.
local function find_parent()
  local refs, err = git { "for-each-ref", "--format=%(objectname) %(refname)", "refs/heads", "refs/remotes" }
  if not refs then return nil, err end
  local current = git { "symbolic-ref", "-q", "HEAD" } -- nil when detached

  local mains, tips = {}, {}
  for sha, ref in refs:gmatch "(%x+) (%S+)" do
    for _, m in ipairs(MAIN_BRANCHES) do
      if ref == "refs/heads/" .. m or ref == "refs/remotes/origin/" .. m then table.insert(mains, ref) end
    end
    -- shortcut: local branches only, so a parent that exists only on the remote is missed; add refs/remotes if needed
    if ref ~= current and ref:find("refs/heads/", 1, true) == 1 then tips[sha] = tips[sha] or ref:sub(12) end
  end
  if #mains == 0 then return nil, "No main/master branch found" end

  local base = git(vim.list_extend({ "merge-base", "HEAD" }, mains))
  if not base then return nil, "No common ancestor with " .. table.concat(mains, ", ") end

  local commits = git { "rev-list", base .. "..HEAD" }
  if not commits or commits == "" then return nil, "No commits beyond the main branch" end
  local first = true
  for sha in commits:gmatch "%x+" do
    -- a branch at HEAD itself is a sibling or child, not a parent
    if not first and tips[sha] then return tips[sha], tips[sha] end
    first = false
  end
  return base, "merge-base " .. base:sub(1, 8)
end

local function diffview_parent()
  local rev, label = find_parent()
  if not rev then
    vim.notify(label or "Not a git repository", vim.log.levels.WARN)
    return
  end
  vim.notify("Diffing against " .. label)
  vim.cmd("DiffviewOpen " .. rev .. "..HEAD --imply-local")
end

---@type LazySpec
return {
  "AstroNvim/astrocore",
  ---@type AstroCoreOpts
  opts = {
    commands = {
      DiffviewParent = { diffview_parent, desc = "Diffview current branch against its parent branch" },
    },
    mappings = {
      n = {
        ["<Leader>gD"] = { "<Cmd>DiffviewParent<CR>", desc = "Diffview against parent branch" },
      },
    },
  },
}
