# Kyan's hosts. README.md maps the repo.

load("//hosts/fstestmac/host.star", "fstestmac")
load("//hosts/fstestvm/host.star", "fstestvm")
load("//hosts/g815/host.star", "g815")
load("//hosts/mbp14/host.star", "mbp14")

hosts = [g815, mbp14, fstestmac] + fstestvm
