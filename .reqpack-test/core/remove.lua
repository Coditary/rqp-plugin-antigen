return {
  name = "antigen remove installed bundle",
  request = {
    action = "remove",
    system = "antigen",
    packages = {
      { action = "remove", name = "zsh-users/zsh-autosuggestions" }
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
    { match = "cat '$HOME/.reqpack-data/antigen/state/bundles.tsv'", exitCode = 0, stdout = "zsh-users/zsh-autosuggestions\thttps://github.com/zsh-users/zsh-autosuggestions.git\t\t$HOME/.reqpack-data/antigen/bundles/zsh-users__zsh-autosuggestions\n", stderr = "", success = true },
    { match = "rm -rf '$HOME/.reqpack-data/antigen/bundles/zsh-users__zsh-autosuggestions'", exitCode = 0, stdout = "", stderr = "", success = true },
    { match = "mkdir -p '$HOME/.reqpack-data/antigen' '$HOME/.reqpack-data/antigen/bundles' '$HOME/.reqpack-data/antigen/state'", exitCode = 0, stdout = "", stderr = "", success = true },
    { match = "printf %s '' > '$HOME/.reqpack-data/antigen/state/bundles.tsv'", exitCode = 0, stdout = "", stderr = "", success = true },
  },
  expect = {
    success = true,
    events = { "deleted", "success" },
  }
}
