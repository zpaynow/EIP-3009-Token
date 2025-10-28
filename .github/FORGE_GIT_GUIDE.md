# Git Configuration for Forge Projects

## Why `lib/` Should NOT Be in `.gitignore`

In Forge/Foundry projects, the `lib/` directory contains **git submodules**, not regular files. Here's how it works:

### ✅ Correct Setup (What We Have)

```gitignore
# .gitignore - lib/ is NOT ignored
cache/
out/
.env
# lib/ is intentionally NOT listed here
```

### 📦 Git Submodules Explained

**Submodules** are references to other git repositories at specific commits. They allow you to:

1. **Pin exact versions** of dependencies
2. **Track updates** across the team
3. **Ensure reproducible builds**

### 🔍 How to Verify Proper Setup

```bash
# Check submodules are registered
cat .gitmodules
# Should show:
# [submodule "lib/forge-std"]
# [submodule "lib/openzeppelin-contracts"]

# Check git status (submodules appear as single entries)
git status
# Should show:
# new file:   lib/forge-std
# new file:   lib/openzeppelin-contracts
# NOT hundreds of individual files!
```

### 🚀 Working with Submodules

#### For New Contributors Cloning the Repo

```bash
# Clone with submodules
git clone --recurse-submodules <repo-url>

# Or if already cloned without submodules:
git submodule update --init --recursive
```

#### Installing New Dependencies

```bash
# Forge automatically handles submodules
forge install <org>/<repo>

# Example:
forge install OpenZeppelin/openzeppelin-contracts
```

#### Updating Dependencies

```bash
# Update all submodules to latest
forge update

# Update specific submodule
forge update lib/openzeppelin-contracts
```

### 📂 What Gets Tracked

| Path | Tracked? | How? |
|------|----------|------|
| `lib/forge-std` | ✅ Yes | As git submodule (pointer to commit) |
| `lib/openzeppelin-contracts` | ✅ Yes | As git submodule (pointer to commit) |
| `lib/*/src/**/*.sol` | ⚠️ Indirectly | Via submodule pointer |
| `.gitmodules` | ✅ Yes | Regular git file |
| `cache/` | ❌ No | Build artifact (in .gitignore) |
| `out/` | ❌ No | Build artifact (in .gitignore) |

### 🔧 Current Configuration

```bash
# .gitmodules (automatically maintained by forge)
[submodule "lib/forge-std"]
    path = lib/forge-std
    url = https://github.com/foundry-rs/forge-std

[submodule "lib/openzeppelin-contracts"]
    path = lib/openzeppelin-contracts
    url = https://github.com/OpenZeppelin/openzeppelin-contracts
```

### ⚠️ Common Mistakes to Avoid

#### ❌ DON'T: Add `lib/` to `.gitignore`
```gitignore
# WRONG!
lib/
```
This would ignore your dependency tracking!

#### ❌ DON'T: Add submodule contents as regular files
```bash
# WRONG!
git add lib/forge-std/src/**
```
This creates a mess and loses the benefits of submodules.

#### ✅ DO: Use forge install and let it manage submodules
```bash
# CORRECT!
forge install OpenZeppelin/openzeppelin-contracts
git add .gitmodules lib/openzeppelin-contracts
```

### 📚 Benefits of This Approach

1. **Version Pinning**: Exact commit hash is tracked
2. **Reproducibility**: Everyone gets the same dependency versions
3. **Clean Diffs**: Only submodule pointer changes, not thousands of files
4. **Easy Updates**: `forge update` handles everything
5. **Space Efficient**: Submodules are shallow clones

### 🔄 Complete Workflow Example

```bash
# 1. Clone project
git clone --recurse-submodules git@github.com:org/repo.git
cd repo

# 2. Install new dependency
forge install Solmate/solmate

# 3. Commit the changes
git add .gitmodules lib/solmate
git commit -m "Add solmate dependency"

# 4. Update dependencies later
forge update
git add lib/
git commit -m "Update dependencies"
```

## Summary

- ✅ `lib/` should **NOT** be in `.gitignore`
- ✅ Dependencies are tracked as git **submodules**
- ✅ Use `forge install` to add dependencies
- ✅ Use `forge update` to update them
- ✅ Commit `.gitmodules` and `lib/<module>` pointers
- ❌ Never add individual submodule files to git
