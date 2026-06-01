return {
  name = "antigen update installed bundle",
  request = {
    action = "update",
    system = "antigen",
    packages = {
      { action = "update", name = "zsh-users/zsh-autosuggestions" }
    },
  },
  fixtureDirs = {
    ".reqpack-data/antigen/state",
  },
  fixtureFiles = {
    {
      path = ".reqpack-data/antigen/state/bundles.tsv",
      content = "zsh-users/zsh-autosuggestions\thttps://github.com/zsh-users/zsh-autosuggestions.git\t\t$HOME/.reqpack-data/antigen/bundles/zsh-users__zsh-autosuggestions\n",
    },
  },
  fakeExec = {
    { match = "command -v 'git' >/dev/null 2>&1", exitCode = 0, stdout = "", stderr = "", success = true },
    { match = "test -d '$HOME/.reqpack-data/antigen/antigen/.git'", exitCode = 0, stdout = "", stderr = "", success = true },
    { match = "cat '$HOME/.reqpack-data/antigen/state/bundles.tsv'", exitCode = 0, stdout = "zsh-users/zsh-autosuggestions\thttps://github.com/zsh-users/zsh-autosuggestions.git\t\t$HOME/.reqpack-data/antigen/bundles/zsh-users__zsh-autosuggestions\n", stderr = "", success = true },
    { match = "git -C '$HOME/.reqpack-data/antigen/bundles/zsh-users__zsh-autosuggestions' pull --ff-only", exitCode = 0, stdout = "Updating abc..def\n", stderr = "", success = true },
    { match = "git -C '$HOME/.reqpack-data/antigen/bundles/zsh-users__zsh-autosuggestions' rev-parse HEAD", exitCode = 0, stdout = "def456\n", stderr = "", success = true },
  },
  expect = {
    success = true,
    events = { "updated", "success" },
  }
}
