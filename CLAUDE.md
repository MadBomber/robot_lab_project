# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Workspace Overview

This directory is the **RobotLab project workspace** — 13 closely related Ruby gems that together form the RobotLab multi-robot LLM framework, plus the `robot_lab-experiment` Rails app and the independent `aia` CLI gem. Each subdirectory is an independent git repo with its own Gemfile, tests, and `CLAUDE.md`.

| Repo | Purpose |
|------|---------|
| `robot_lab` | Core framework: robots, networks, MCP, memory. Imposes no execution limitations of its own. |
| `robot_lab-am` | Activity monitor — watches git/terminal/Claude Code session activity to infer intent for `robot_lab-to`. One-shot `am snapshot` plus continuous daemon (`am start\|stop\|status`, launchd via `am install`). Standalone: uses RubyLLM directly, no robot_lab dependency. |
| `robot_lab-a2a` | Agent2Agent (A2A) protocol adapter over HTTP+SSE |
| `robot_lab-audit` | SQLite-backed execution audit log via the Hook system |
| `robot_lab-cyborg` | Human-in-the-network peer worker — a person participates in a network alongside robots |
| `robot_lab-discovery` | Zeroconf/mDNS service discovery for robots and networks |
| `robot_lab-document_store` | Vector embeddings & semantic search (fastembed + TF-IDF fallback) |
| `robot_lab-durable` | Cross-session persistent learning |
| `robot_lab-ractor` | CPU parallelism via Ractors |
| `robot_lab-rails` | ActiveJob, generators, Turbo broadcasts for Rails apps |
| `robot_lab-sandbox` | OS-level confinement (macOS Seatbelt) for skill scripts; opt-in, off unless required |
| `robot_lab-to` | Autonomous overnight loop ("takeover") — iterates a robot toward an objective, committing each step |
| `robot_lab-web` | Web console for driving robots (Sinatra + HTMX + SSE) |
| `robot_lab-experiment` | Rails 8.1 app (not a gem): four-stage AI coding pipeline (planning → implementation → review → PR) built on robot_lab |
| `aia` | AI Assistant CLI gem — independent, not part of the robot_lab family |
| `robot_lab-tokenizer` | Fork of `ankane/tokenizers-ruby` (`MadBomber/robot_lab-tokenizer`), not a robot_lab gem. Its `ruby-4.1` branch is what `robot_lab`'s Gemfile uses on Ruby 4.1+, because the released `tokenizers` 0.7.0 does not build there. Remotes: `origin` = the fork, `upstream` = ankane. Drop it once a `tokenizers` release newer than 0.7.0 ships. |

When working inside a specific sub-repo, that sub-repo's `CLAUDE.md` takes precedence.

## Common Commands (run inside a sub-repo)

```bash
bundle exec rake test              # All tests with SimpleCov coverage gates
bundle exec rake test_verbose      # Verbose test output
bundle exec rake test_file[path]   # Single test file (robot_lab core)
ruby -Ilib:test test/some_test.rb  # Single test (extension gems)
bundle exec rake integration       # Integration tests only (robot_lab core)
bundle exec rubocop                # Lint
bundle exec rubocop -a             # Auto-fix lint
asgard quality                     # All *_check gates in parallel (tests + coverage,
                                   #   rubocop, flog, flay, reek, fasterer, typos, ...)
bin/console                        # IRB shell with gem loaded
```

Quality gates and doc tasks are asgard's job (each gem's `.loki` imports the
shared `madbomber/dev/*.loki` task files); Rakefiles keep only the test suite
and bundler gem tasks that asgard delegates to. Some extension gems still
carry a legacy `rake quality` — asgard is the canonical runner everywhere.

Coverage thresholds enforced in CI: **95% line, 75% branch**. Flog gates: warn ≥20, fail ≥50 per method.

## Architecture: How the Gems Relate

```
robot_lab  (core)
  ├── robot_lab-a2a             depends on robot_lab + simple_a2a
  ├── robot_lab-audit           depends on robot_lab + sqlite3
  ├── robot_lab-cyborg          depends on robot_lab
  ├── robot_lab-discovery       depends on robot_lab + zeroconf
  ├── robot_lab-document_store  depends on robot_lab
  ├── robot_lab-durable         depends on robot_lab
  ├── robot_lab-ractor          depends on robot_lab
  ├── robot_lab-rails           depends on robot_lab
  ├── robot_lab-sandbox         depends on robot_lab
  ├── robot_lab-to              depends on robot_lab + myway_config
  └── robot_lab-web             depends on robot_lab + sinatra/phlex
```

Extension gems register themselves at load time via `RobotLab.register_extension`. During cross-gem development, `Gemfile` in extension repos points to the local `robot_lab` path via `gem "robot_lab", path: "../robot_lab"`.

## robot_lab Core Architecture

- **`RobotLab.build()`** / **`RobotLab.create_network()`** — primary factory methods
- **`Robot`** — subclasses `RubyLLM::Agent`; wraps a persistent chat, template-based prompts, tools, MCP clients, and a memory store. Use `robot.run("...")` to interact
- **`Network`** — orchestrates multiple robots sequentially with a routing lambda (`->(args) { [...robot_names...] or nil }`)
- **`RunConfig`** — configuration cascade: global → network → robot → template front matter → task → runtime. Merge semantics: more-specific wins
- **`Memory`** — key-value store with reserved keys (`:data`, `:results`, `:messages`, `:session_id`, `:cache`); optional Redis backend
- **`Tool`** — base class for robot capabilities; exceptions are caught and returned as text to the LLM by default

### Template Format

Templates are `.md` files with YAML front matter in the configured prompts directory:

```markdown
---
description: A helpful assistant
parameters:
  company_name: null   # null = required
  tone: friendly
model: claude-sonnet-4
temperature: 0.7
---
You are a helpful assistant for <%= company_name %>.
```

Front matter LLM keys (`model`, `temperature`, `top_p`, etc.) and `tools`/`mcp` lists are all supported. Constructor-provided values always override front matter.

## Key Configuration

Config cascades from `defaults.yml` → `~/.config/robot_lab/config.yml` → `./config/robot_lab.yml` → env vars (`ROBOT_LAB_*`, double underscore for nesting) → constructor params.

LLM API keys are passed as env vars per provider (e.g. `ANTHROPIC_API_KEY`, `OPENAI_API_KEY`).

## Extension Gem Patterns

- **robot_lab-a2a**: Adapts `RobotLab::Robot` / `RobotLab::Network` to the A2A HTTP+SSE protocol. Two adapter modes: `:acp_tool` (injects `AskUserTool` for multi-turn input) and `:io_bridge` (replaces I/O streams). Supersedes the retired `robot_lab-acp` gem.
- **robot_lab-audit**: SQLite-backed execution audit log via `RobotLab::Hook`. `RobotLab::Audit.enable(db_path:)` wires it globally. Records network runs, robot invocations, tool calls, and errors with timestamps and duration for post-mortem analysis.
- **robot_lab-document_store**: `RobotLab::DocumentStore` — add documents, query by semantic similarity. Uses fastembed when available, falls back to TF-IDF cosine
- **robot_lab-durable**: Persistence layer for robot memory and learned behaviors across sessions
- **robot_lab-ractor**: `RobotLab::RactorPool` for CPU-parallel robot execution; configured via `ractor_pool_size` in RunConfig
- **robot_lab-sandbox**: Installs `RobotLab::Sandbox::Executor` as `RobotLab::ScriptTool.executor` at load time, giving skill scripts OS-level confinement. On macOS, wraps script execution in a generated deny-by-default `sandbox-exec` (Seatbelt) profile derived from the intersection of a skill's declared `Capabilities` and a configured ceiling (`config.sandbox.*`); elsewhere it's a passthrough. Still opt-in via `config.sandbox.enabled` (default `false`) even once required — core itself has no sandboxing and runs scripts unconfined with no timeout unless this gem is loaded.
- **robot_lab-to**: Autonomous loop ("takeover") harness. `RobotLab::To.run(objective, **opts)` or `robot-to` CLI. Per-iteration: fresh robot + `SubmitResultTool` → commit on success / `reset --hard` on failure. Cross-iteration memory via `notes.md` injected into each robot's system prompt. Run state in `.robot_lab_to/runs/<run_id>/`. Stop conditions: `max_iterations`, `max_tokens`, `max_consecutive_failures`, natural-language `stop_when`.
