load("//lib/paths.star", "LIBEXEC")
load("//lib/units.star", "oneshot")

# A local model for quick fixes in canarycode-cli, which lists whatever Ollama on 127.0.0.1:11434 has.
# qwen3.5:4b was the best of seven on the g815 (8 of 10 small fixes, about 20 s each) while staying
# on the GPU beside the desktop. The 9B models spill half onto the CPU and stall the machine.
MODEL = "qwen3.5:4b"

# Ollama's default on an 8 GB card is a 4k context. The quick agent's prompt is about 2k tokens, and
# 16k is the most that keeps the model inside the 5 GB of video memory the desktop leaves free.
MODELFILE = "FROM %s\nPARAMETER num_ctx 16384\n" % MODEL

# The ollama client panics without HOME, which a system unit does not set. The base tag is removed
# after the create (quickfix keeps its layers): under its own name it runs at Ollama's 4k default
# while canarycode-cli reads 262k from it, so picking it there fails every prompt.
CREATE = """#!/bin/sh
export HOME=/root
stamp=/var/lib/fspec-ollama-quickfix
until ollama list >/dev/null 2>&1; do sleep 1; done
if cmp -s /etc/ollama/quickfix.Modelfile "$stamp" && ollama show quickfix >/dev/null 2>&1; then exit 0; fi
ollama pull %s && ollama create quickfix -f /etc/ollama/quickfix.Modelfile && ollama rm %s &&
    cp /etc/ollama/quickfix.Modelfile "$stamp"
""" % (MODEL, MODEL)

# bare: without it canarycode-cli sends CLAUDE.md, which is larger than the model's whole context.
# Shell asks every time: sudo is passwordless here, and in testing the model edited the live /etc
# when it was asked about a copy.
AGENT = """---
description: Small fixes on this machine with the local model
mode: primary
bare: true
model: ollama/quickfix:latest
permissions:
  - { action: "*", resource: "*", effect: deny }
  - { action: read, resource: "*", effect: allow }
  - { action: glob, resource: "*", effect: allow }
  - { action: grep, resource: "*", effect: allow }
  - { action: edit, resource: "*", effect: allow }
  - { action: write, resource: "*", effect: allow }
  - { action: external_directory, resource: "*", effect: ask }
  - { action: shell, resource: "*", effect: ask }
---
You fix small problems on a Linux machine: config files, shell scripts, systemd units, fspec Starlark specs, network settings.

- Look before you change anything: read the file or run the command that shows the problem.
- Make the smallest edit that fixes it. Keep everything else in the file as it is.
- After an edit, check it when a quick check exists (run the test, parse the file).
- Then say in one or two sentences what was wrong and what you changed.
"""

def local_llm():
    return [
        pkg("ollama-cuda", source = pacman(), services = [service("ollama")]),
        file("/etc/ollama/quickfix.Modelfile", content = MODELFILE),
        file(LIBEXEC + "/ollama-quickfix", content = CREATE, perms = "0755"),
        oneshot(
            "ollama-quickfix",
            LIBEXEC + "/ollama-quickfix",
            "Local model for canarycode's quick agent",
            unit = {"After": ["ollama.service", "network-online.target"], "Requires": "ollama.service", "Wants": "network-online.target"},
            TimeoutStartSec = 1800,
        ),
        file("~/.config/canarycode/agents/quick.md", content = AGENT),
    ]
