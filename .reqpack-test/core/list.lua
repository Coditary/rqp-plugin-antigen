return {
  name = "antigen list installed bundles",
  request = {
    action = "list",
    system = "antigen",
  },
  fixtureDirs = {
    ".reqpack-data/antigen/state",
  },
  fixtureFiles = {
    {
      path = ".reqpack-data/antigen/state/bundles.tsv",
      content = table.concat({
        "zsh-users/zsh-autosuggestions\thttps://github.com/zsh-users/zsh-autosuggestions.git\t\t$HOME/.reqpack-data/antigen/bundles/zsh-users__zsh-autosuggestions",
        "zsh-users/zsh-syntax-highlighting\thttps://github.com/zsh-users/zsh-syntax-highlighting.git\t\t$HOME/.reqpack-data/antigen/bundles/zsh-users__zsh-syntax-highlighting",
        "",
      }, "\n"),
    },
  },
  fakeExec = {
    { match = "cat '$HOME/.reqpack-data/antigen/state/bundles.tsv'", exitCode = 0, stdout = "zsh-users/zsh-autosuggestions\thttps://github.com/zsh-users/zsh-autosuggestions.git\t\t$HOME/.reqpack-data/antigen/bundles/zsh-users__zsh-autosuggestions\nzsh-users/zsh-syntax-highlighting\thttps://github.com/zsh-users/zsh-syntax-highlighting.git\t\t$HOME/.reqpack-data/antigen/bundles/zsh-users__zsh-syntax-highlighting\n", stderr = "", success = true },
    { match = "git -C '$HOME/.reqpack-data/antigen/bundles/zsh-users__zsh-autosuggestions' rev-parse HEAD", exitCode = 0, stdout = "abc123\n", stderr = "", success = true },
    { match = "git -C '$HOME/.reqpack-data/antigen/bundles/zsh-users__zsh-syntax-highlighting' rev-parse HEAD", exitCode = 0, stdout = "fedcba\n", stderr = "", success = true },
  },
  expect = {
    success = true,
    events = { "listed" },
    resultCount = 2,
    resultName = "zsh-users/zsh-autosuggestions",
    resultVersion = "abc123",
  }
}
