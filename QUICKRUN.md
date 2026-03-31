# Quick Run: SWE-bench Verified

Run [mini-swe-agent](https://github.com/pbelcak/mini-swe-agent) on [SWE-bench Verified](https://www.swebench.com/) via an NVIDIA LiteLLM proxy endpoint.

## Prerequisites

- Python 3.10+
- Docker (the SWE-bench evaluation uses pre-built Docker images per instance)
- An NVIDIA inference API key

## Setup

1. Clone the repository:

```bash
git clone https://github.com/pbelcak/mini-swe-agent.git
cd mini-swe-agent
```

2. Create and activate a virtual environment:

```bash
python3 -m venv .venv
source .venv/bin/activate
```

3. Install mini-swe-agent:

```bash
pip install -e .
```

4. Create a `.env` file in the project root:

```
export NVAPI_KEY=<your-nvidia-api-key>
export MODEL_ANTHROPIC=nvidia_nim/azure/anthropic/claude-opus-4-5
export NVIDIA_BASE_URL=https://inference-api.nvidia.com
export MSWEA_COST_TRACKING=ignore_errors
```

5. Make sure Docker is running.

## Usage

```bash
./run_swebench.sh [OPTIONS]
```

The script loads credentials and model config from `.env`. CLI options override `.env` values.

### Options

| Flag | Default | Description |
|------|---------|-------------|
| `--split SPLIT` | `test` | Dataset split (`test`, `dev`) |
| `--workers N` | `1` | Parallel workers |
| `--slice START:END` | `0:1` | Instance slice (e.g. `0:5` for first 5) |
| `--output DIR` | `results/` | Output directory |
| `--model NAME` | from `.env` | Override model name |
| `--api-base URL` | from `.env` | Override API endpoint |
| `--api-key KEY` | from `.env` | Override API key |

### Examples

```bash
# Run first instance only (default)
./run_swebench.sh

# Run first 20 instances with 8 workers
./run_swebench.sh --workers 8 --slice 0:20

# Run all instances
./run_swebench.sh --workers 8 --slice ""

# Run dev split
./run_swebench.sh --split dev
```

### VS Code

A launch configuration is provided in `.vscode/launch.json` for debugging with breakpoints. It runs the same command as the shell script.

## How it works

For each SWE-bench instance, the runner:

1. Pulls a pre-built Docker image (`swebench/sweb.eval.x86_64.<instance_id>`) containing the repository at the correct commit with all dependencies installed, rooted at `/testbed`
2. Starts a container and runs the mini-swe-agent inside it
3. The agent receives the problem statement and iteratively issues bash commands to explore, edit, and test code
4. On completion, the agent submits a git patch
5. Trajectories and predictions are saved to the output directory

## Relevant files

```
.env                  # API credentials (not committed)
.vscode/launch.json   # VS Code debug configuration
model_registry.json   # litellm cost tracking for nvidia_nim models
run_swebench.sh       # Main run script
results/              # Output directory (not committed)
```

## Cost tracking

`model_registry.json` registers the NVIDIA model with litellm for cost tracking at $5/M input tokens and $25/M output tokens. Each instance has a default cost limit of $3.
