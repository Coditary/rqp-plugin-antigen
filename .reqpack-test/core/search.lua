return {
  name = "antigen search explicit bundle ref",
  request = {
    action = "search",
    system = "antigen",
    prompt = "zsh-users/zsh-autosuggestions",
  },
  fakeExec = {
    { match = "cat '$HOME/.reqpack-data/antigen/state/bundles.tsv'", exitCode = 1, stdout = "", stderr = "", success = false },
  },
  expect = {
    success = true,
    events = { "searched" },
    resultCount = 1,
    resultName = "zsh-users/zsh-autosuggestions",
  }
}
