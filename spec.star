# Kyan's hosts. README.md maps the repo.

load("//hosts/fstestmac/host.star", "fstestmac")
load("//hosts/fstestvm/host.star", "fstestvm")
load("//hosts/g815/host.star", "g815")
load("//hosts/mbp14/host.star", "mbp14")
load("//hosts/skaibox/host.star", "skaibox")
load("//hosts/studio/host.star", "studio")

hosts = [g815, mbp14, studio, skaibox, fstestmac] + fstestvm
