# Support

The configs target Linux and UNIX. A person can copy a file onto such a machine by hand.

`setup.sh` runs only on Omarchy on Arch. It checks for `pacman` and `/usr/share/omarchy`, and it exits if either is missing. That limit belongs to the bootstrap, not to the repository.

`port-ai-skills` ports the AI rules and skills into another repository. It does not install the shell or vim files.

omarchy-assistant is a separate repository. On an Omarchy machine it supplies the OS-level agent layer. The private system manifest in this repository is that machine's state, written by omarchy-assistant.

macOS and other UNIX systems can use the portable files. This repository does not ship a bootstrap for them.
