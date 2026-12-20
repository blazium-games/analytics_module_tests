# Analytics Module Tests

<p align="center"><img src=".github/readme/card.png" width="100%" alt="Analytics module tests for Blazium Engine"></p>

**Analytics:** Opt-in game analytics: queue events to a JSONL file, respect consent and anonymous mode, and flush to your endpoint.

Main classes: `Analytics`.

## Watch it run

<a href="https://github.com/blazium-games/blazium-assets/blob/main/Marketing/Videos/modules/module-analytics-walkthrough.mp4"><img src=".github/readme/results.png" width="100%" alt="The Analytics tests running on Blazium 0.9.83"></a>

Recorded on 2026-12-19 with the released Blazium 0.9.83 editor for Windows (Godot 4.8 line): **The smoke test finished without errors.** [Watch the walkthrough](https://github.com/blazium-games/blazium-assets/blob/main/Marketing/Videos/modules/module-analytics-walkthrough.mp4) (23 s). It shows the test files, the code of one test and the real run, with nothing typed by hand.

Run the same tests yourself from this folder. The [Blazium CLI](https://blazium.app/download/cli) downloads the exact editor version and gives you its path, so you test on the same build as the recording:

```bash
blazium-cli install 0.9.83
"$(blazium-cli editors path 0.9.83)" --headless --path . -s run_tests.gd
```

In PowerShell:

```powershell
blazium-cli install 0.9.83
& (blazium-cli editors path 0.9.83) --headless --path . -s run_tests.gd
```

To try another build, install it by version number (`blazium-cli install <version>`) and pass that number to `editors path`. `blazium-cli editors` lists what you have installed.

A test suite and example project for the **Analytics** module built for the [Blazium Engine](https://github.com/blazium-games/blazium).

## Features

- Headless `run_tests.gd` checks that the singleton exists, that `track()` appends a JSONL queue event, and that game-context properties are present (`os_name`, `locale`) while editor-only keys are not. Anonymous events omit `device_uid`.
- Interactive scene: Track custom event, Flush, Set consent, Toggle anonymous, Refresh queue.
- Optional live flush against [example_analytics_server](https://github.com/blazium-games/example_analytics_server) when `ANALYTICS_LIVE=1`.

This project is a **game** consumer of the SDK. It does not exercise editor-demographic events.

## Requirements

- A Blazium editor built with `editor_analytics=yes`, or an export template built with `analytics=yes`.
- Optional full loop: [example_analytics_server](https://github.com/blazium-games/example_analytics_server).

Default Project Settings: `application/analytics/enabled=true`, `app_id=analytics-module-test`, `build_id=dev-local`, empty endpoint (queue only). Set `application/analytics/endpoint` or `ANALYTICS_ENDPOINT` for a live POST.

## Running Tests

Queue-only (no HTTP):

```bash
blazium --headless --path . -s run_tests.gd
```

Or set `BLAZIUM_BIN` to a built editor/console binary (or pass `-Blazium` to the PowerShell script). Scripts also look for a sibling `../base_blazium/bin/` if you keep the engine checkout next to this folder.

Live e2e (server + host Blazium). Compose expects this repo and `example_analytics_server` as siblings:

```text
docker compose up --build --wait
# Windows:
powershell -File scripts/run_module_tests.ps1
# Unix:
BLAZIUM_BIN=blazium ./scripts/run_module_tests.sh
```

Server contract smoke (no Blazium required):

```text
docker compose --profile test up --build --abort-on-container-exit
```

## License

MIT — see [LICENSE](LICENSE).
