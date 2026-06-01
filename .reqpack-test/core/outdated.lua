return {
  name = "antigen outdated bundle by upstream head",
  request = {
    action = "outdated",
    system = "antigen",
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
    { match = "git -C '$HOME/.reqpack-data/antigen/bundles/zsh-users__zsh-autosuggestions' rev-parse HEAD", exitCode = 0, stdout = "abc123\n", stderr = "", success = true },
    { match = "git -C '$HOME/.reqpack-data/antigen/bundles/zsh-users__zsh-autosuggestions' rev-parse --abbrev-ref --symbolic-full-name '@{upstream}'", exitCode = 0, stdout = "origin/main\n", stderr = "", success = true },
    { match = "git -C '$HOME/.reqpack-data/antigen/bundles/zsh-users__zsh-autosuggestions' remote update --prune --dry-run", exitCode = 0, stdout = "", stderr = "", success = true },
    { match = "git -C '$HOME/.reqpack-data/antigen/bundles/zsh-users__zsh-autosuggestions' rev-parse '@{upstream}'", exitCode = 0, stdout = "def456\n", stderr = "", success = true },
  },
  expect = {
    success = true,
    events = { "outdated" },
    resultCount = 1,
    resultName = "zsh-users/zsh-autosuggestions",
    resultVersion = "abc123",
  }
}
