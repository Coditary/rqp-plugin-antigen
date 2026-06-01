return {
  name = "antigen info installed bundle",
  request = {
    action = "info",
    system = "antigen",
    prompt = "zsh-users/zsh-autosuggestions",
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
    { match = "cat '$HOME/.reqpack-data/antigen/state/bundles.tsv'", exitCode = 0, stdout = "zsh-users/zsh-autosuggestions\thttps://github.com/zsh-users/zsh-autosuggestions.git\t\t$HOME/.reqpack-data/antigen/bundles/zsh-users__zsh-autosuggestions\n", stderr = "", success = true },
    { match = "git -C '$HOME/.reqpack-data/antigen/bundles/zsh-users__zsh-autosuggestions' symbolic-ref refs/remotes/origin/HEAD", exitCode = 0, stdout = "refs/remotes/origin/main\n", stderr = "", success = true },
    { match = "git -C '$HOME/.reqpack-data/antigen/bundles/zsh-users__zsh-autosuggestions' rev-parse HEAD", exitCode = 0, stdout = "abc123\n", stderr = "", success = true },
  },
  expect = {
    success = true,
    events = { "informed" },
    resultName = "zsh-users/zsh-autosuggestions",
    resultVersion = "abc123",
  }
}
