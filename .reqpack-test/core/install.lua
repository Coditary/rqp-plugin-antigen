return {
  name = "antigen install github bundle",
  request = {
    action = "install",
    system = "antigen",
    packages = {
      { action = "install", name = "zsh-users/zsh-autosuggestions" }
    },
  },
  fakeExec = {
    {
      match = "command -v 'git' >/dev/null 2>&1",
      exitCode = 0,
      stdout = "",
      stderr = "",
      success = true,
    },
    {
      match = "test -d '$HOME/.reqpack-data/antigen/antigen/.git'",
      exitCode = 1,
      stdout = "",
      stderr = "",
      success = false,
    },
    {
      match = "mkdir -p '$HOME/.reqpack-data/antigen' '$HOME/.reqpack-data/antigen/bundles' '$HOME/.reqpack-data/antigen/state'",
      exitCode = 0,
      stdout = "",
      stderr = "",
      success = true,
    },
    {
      match = "git clone --depth 1 'https://github.com/zsh-users/antigen.git' '$HOME/.reqpack-data/antigen/antigen'",
      exitCode = 0,
      stdout = "",
      stderr = "",
      success = true,
    },
    {
      match = "cat '$HOME/.reqpack-data/antigen/state/bundles.tsv'",
      exitCode = 1,
      stdout = "",
      stderr = "",
      success = false,
    },
    {
      match = "git clone --depth 1 'https://github.com/zsh-users/zsh-autosuggestions.git' '$HOME/.reqpack-data/antigen/bundles/zsh-users__zsh-autosuggestions'",
      exitCode = 0,
      stdout = "",
      stderr = "",
      success = true,
    },
    {
      match = "git -C '$HOME/.reqpack-data/antigen/bundles/zsh-users__zsh-autosuggestions' rev-parse HEAD",
      exitCode = 0,
      stdout = "abc123\n",
      stderr = "",
      success = true,
    },
    {
      match = "mkdir -p '$HOME/.reqpack-data/antigen' '$HOME/.reqpack-data/antigen/bundles' '$HOME/.reqpack-data/antigen/state'",
      exitCode = 0,
      stdout = "",
      stderr = "",
      success = true,
    },
    {
      match = "printf %s 'zsh-users/zsh-autosuggestions\thttps://github.com/zsh-users/zsh-autosuggestions.git\t\t$HOME/.reqpack-data/antigen/bundles/zsh-users__zsh-autosuggestions\n' > '$HOME/.reqpack-data/antigen/state/bundles.tsv'",
      exitCode = 0,
      stdout = "",
      stderr = "",
      success = true,
    },
  },
  expect = {
    success = true,
    commands = {
      "command -v 'git' >/dev/null 2>&1",
      "test -d '$HOME/.reqpack-data/antigen/antigen/.git'",
      "mkdir -p '$HOME/.reqpack-data/antigen' '$HOME/.reqpack-data/antigen/bundles' '$HOME/.reqpack-data/antigen/state'",
      "git clone --depth 1 'https://github.com/zsh-users/antigen.git' '$HOME/.reqpack-data/antigen/antigen'",
      "cat '$HOME/.reqpack-data/antigen/state/bundles.tsv'",
      "git clone --depth 1 'https://github.com/zsh-users/zsh-autosuggestions.git' '$HOME/.reqpack-data/antigen/bundles/zsh-users__zsh-autosuggestions'",
      "git -C '$HOME/.reqpack-data/antigen/bundles/zsh-users__zsh-autosuggestions' rev-parse HEAD",
      "mkdir -p '$HOME/.reqpack-data/antigen' '$HOME/.reqpack-data/antigen/bundles' '$HOME/.reqpack-data/antigen/state'",
      "printf %s 'zsh-users/zsh-autosuggestions\thttps://github.com/zsh-users/zsh-autosuggestions.git\t\t$HOME/.reqpack-data/antigen/bundles/zsh-users__zsh-autosuggestions\n' > '$HOME/.reqpack-data/antigen/state/bundles.tsv'",
    },
    events = { "installed", "success" },
  }
}
