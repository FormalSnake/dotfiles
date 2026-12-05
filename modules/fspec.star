# The host this machine is, for fspec.
def fspec(host):
    return file("/etc/fspec/host", content = host.name + "\n")
