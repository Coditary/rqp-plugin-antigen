return {
  name = "antigen install bundle with branch flag",
  request = {
    action = "install",
    system = "antigen",
    packages = {
      { action = "install", name = "zsh-users/zsh-autosuggestions", flags = { "branch=develop" } }
    },
  },
  fakeExec = {
    { match = "command -v 'git' >/dev/null 2>&1", exitCode = 0, stdout = "", stderr = "", success = true },
    { match = "test -d '$HOME/.reqpack-data/antigen/antigen/.git'", exitCode = 0, stdout = "", stderr = "", success = true },
    { match = "cat '$HOME/.reqpack-data/antigen/state/bundles.tsv'", exitCode = 1, stdout = "", stderr = "", success = false },
    { match = "git clone --depth 1 --branch 'develop' 'https://github.com/zsh-users/zsh-autosuggestions.git' '$HOME/.reqpack-data/antigen/bundles/zsh-users__zsh-autosuggestions'", exitCode = 0, stdout = "", stderr = "", success = true },
    { match = "git -C '$HOME/.reqpack-data/antigen/bundles/zsh-users__zsh-autosuggestions' rev-parse HEAD", exitCode = 0, stdout = "def456\n", stderr = "", success = true },
    { match = "mkdir -p '$HOME/.reqpack-data/antigen' '$HOME/.reqpack-data/antigen/bundles' '$HOME/.reqpack-data/antigen/state'", exitCode = 0, stdout = "", stderr = "", success = true },
    { match = "printf %s 'zsh-users/zsh-autosuggestions\thttps://github.com/zsh-users/zsh-autosuggestions.git\tdevelop\t$HOME/.reqpack-data/antigen/bundles/zsh-users__zsh-autosuggestions\n' > '$HOME/.reqpack-data/antigen/state/bundles.tsv'", exitCode = 0, stdout = "", stderr = "", success = true },
  },
  expect = {
    success = true,
    events = { "installed", "success" },
  }
}
