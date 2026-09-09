# RobotLab Project

Research into an extensions-based community of robots (aka agents) built on top of the [RubyLLM](https://rubyllm.com) framework. This work explores multi-robot orchestration, inter-agent communication protocols, and persistent agent memory — production use is not intended as a design goal.

## Prerequisites

Install the required CLI tools via Homebrew and RubyGems:

```sh
brew install direnv
gem install asgard rake
```

`asgard` is the CLI took that organizes development tasks in `.loki` files using Thor.  Some tasks are still defined in `Rakefile` so the rake gem will be needed for those tasks.

```sh
asgard -t # will list all defined tasks
```

Add the `direnv` hook to your shell profile if you haven't already — see the [direnv setup guide](https://direnv.net/docs/hook.html).

## Local Development Setup

Clone this workspace repository, then let `asgard` pull in all the individual gem repos:

```sh
git clone https://github.com/MadBomber/robot_lab_project.git
cd robot_lab_project
direnv allow
asgard clone
```

`direnv allow` loads `.envrc`, which establishes the default system environment variables for this project.

## Core Gem

| Gem | Description |
|-----|-------------|
| [robot_lab](https://github.com/MadBomber/robot_lab) | Core framework — robots, networks, MCP integration, memory, and streaming |

## Extensions

| Gem | Description |
|-----|-------------|
| [robot_lab-a2a](https://github.com/MadBomber/robot_lab-a2a) | Exposes robots and networks as agents over the Agent2Agent (A2A) HTTP+SSE protocol |
| [robot_lab-audit](https://github.com/MadBomber/robot_lab-audit) | SQLite-backed execution audit log — captures network runs, robot invocations, tool calls, and errors for post-mortem analysis |
| [robot_lab-document_store](https://github.com/MadBomber/robot_lab-document_store) | Vector embeddings and semantic search using fastembed with a TF-IDF fallback |
| [robot_lab-durable](https://github.com/MadBomber/robot_lab-durable) | Persistent cross-session learning and memory for robots |
| [robot_lab-ractor](https://github.com/MadBomber/robot_lab-ractor) | CPU-parallel robot execution via Ruby Ractors |
| [robot_lab-rails](https://github.com/MadBomber/robot_lab-rails) | Rails integration — ActiveJob, generators, and Turbo Stream callbacks |

## Contribute Your Own Loki Task Files

Everything in this workspace's development workflow — quality gates, git helpers, doc builds, the gem release lifecycle — is driven by `asgard` tasks defined in plain-Ruby `.loki` files. They layer simply: each gem's `.loki` imports the project-level `repo_dev.loki`, which imports shared task files, and a task defined closer to the gem overrides the shared one.

That layering is the invitation: if you've written a `.loki` file that automates something useful — a linter gate, a benchmark runner, a changelog generator, a deploy step — others can drop it into their own projects as easily as you did. Please share it! Open a pull request adding your task file (with a comment block up top explaining what it does and any tools it shells out to), or publish it in your own repo and open an issue here linking to it so it can be listed for others to find.

Task files don't need to be polished — a small task that saves you three commands will save someone else three commands too.

## Why?

Why didn't I just define these different plugins and other projects as git submodules instead of just cloning them within the working directory and putting them in the project's gitignore file?  I don't know.
