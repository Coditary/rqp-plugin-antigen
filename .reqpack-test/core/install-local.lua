return {
  name = "antigen install local unsupported",
  request = {
    action = "install",
    system = "antigen",
    localPath = "/tmp/example-plugin",
  },
  expect = {
    success = false,
    events = { "unavailable", "failed" },
  }
}
