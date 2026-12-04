# A local model for quick fixes in canarycode, which lists whatever Ollama on 127.0.0.1:11434 has.
def local_llm():
    return [
        pkg("ollama-cuda", source = pacman(), services = [service("ollama")]),
    ]
