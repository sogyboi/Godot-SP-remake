import argparse
import json
import subprocess
import sys
import time
from datetime import datetime, timezone
from pathlib import Path


REPO_ROOT = Path(__file__).resolve().parents[1]


def utc_now() -> str:
    return datetime.now(timezone.utc).isoformat()


def safe_name(value: str) -> str:
    return "".join(ch if ch.isalnum() or ch in "-_." else "_" for ch in value)[:160]


def read_targets(path: Path) -> list[str]:
    targets: list[str] = []
    for line in path.read_text(encoding="utf-8").splitlines():
        line = line.strip().lstrip("\ufeff")
        if not line or line.startswith("#"):
            continue
        targets.append(line.split(",")[0].strip())
    return targets


def run_target(args: argparse.Namespace, segment_id: str, index: int, total: int) -> dict:
    command_name = "run-card-hermes" if args.mode == "card" else "run-pull-hermes"
    command = [
        "python",
        "tools\\video_knowledge_miner.py",
        "--warehouse",
        args.warehouse,
        command_name,
        segment_id,
        "--provider",
        args.provider,
        "--model",
        args.model,
        "--max-turns",
        str(args.max_turns),
        "--timeout-seconds",
        str(args.timeout_seconds),
    ]
    if args.no_ingest:
        command.append("--no-ingest")

    log_base = args.report_dir / "logs" / f"{index:02d}_{safe_name(segment_id)}"
    log_base.parent.mkdir(parents=True, exist_ok=True)
    started = utc_now()
    start_perf = time.perf_counter()
    print(f"[{args.agent_name}] {index}/{total} {segment_id}", flush=True)
    try:
        result = subprocess.run(
            command,
            cwd=REPO_ROOT,
            capture_output=True,
            text=True,
            encoding="utf-8",
            errors="replace",
            timeout=args.timeout_seconds + 120,
        )
        stdout = result.stdout or ""
        stderr = result.stderr or ""
        return_code = result.returncode
        error = ""
    except subprocess.TimeoutExpired as exc:
        stdout = exc.stdout or ""
        stderr = exc.stderr or ""
        if isinstance(stdout, bytes):
            stdout = stdout.decode("utf-8", errors="replace")
        if isinstance(stderr, bytes):
            stderr = stderr.decode("utf-8", errors="replace")
        return_code = -1
        error = f"batch timeout after {args.timeout_seconds + 120}s"

    elapsed = round(time.perf_counter() - start_perf, 2)
    finished = utc_now()
    stdout_path = log_base.with_suffix(".stdout.log")
    stderr_path = log_base.with_suffix(".stderr.log")
    stdout_path.write_text(stdout, encoding="utf-8")
    stderr_path.write_text(stderr, encoding="utf-8")
    output_path = ""
    run_id = ""
    ingested = False
    for line in stdout.splitlines():
        if line.startswith("run_id="):
            run_id = line.split("=", 1)[1].strip()
        elif line.startswith("output="):
            output_path = line.split("=", 1)[1].strip()
        elif line.startswith("ingested="):
            ingested = True
    warnings = []
    if return_code != 0:
        warnings.append(f"return_code={return_code}")
    if error:
        warnings.append(error)
    if "Traceback" in stderr or "Traceback" in stdout:
        warnings.append("traceback")
    if "database is locked" in stderr.lower() or "database is locked" in stdout.lower():
        warnings.append("database_locked")
    if "No JSON object found" in stdout or "No JSON object found" in stderr:
        warnings.append("no_json_ingest")

    row = {
        "agent_name": args.agent_name,
        "mode": args.mode,
        "segment_id": segment_id,
        "index": index,
        "total": total,
        "started_at": started,
        "finished_at": finished,
        "elapsed_seconds": elapsed,
        "return_code": return_code,
        "run_id": run_id,
        "output_path": output_path,
        "ingested": ingested,
        "stdout_path": str(stdout_path),
        "stderr_path": str(stderr_path),
        "warnings": "; ".join(warnings),
    }
    print(
        f"[{args.agent_name}] done {segment_id} seconds={elapsed:.2f} "
        f"return={return_code} ingested={ingested} warnings={row['warnings'] or '-'}",
        flush=True,
    )
    return row


def write_summary(report_dir: Path, agent_name: str, rows: list[dict]) -> Path:
    path = report_dir / f"{agent_name}_summary.md"
    ok = [row for row in rows if row["return_code"] == 0]
    ingested = [row for row in rows if row["ingested"]]
    warned = [row for row in rows if row["warnings"]]
    total_elapsed = sum(float(row["elapsed_seconds"]) for row in rows)
    lines = [
        f"# {agent_name} Summary",
        "",
        f"Generated: {utc_now()}",
        "",
        f"- Targets: {len(rows)}",
        f"- Return code 0: {len(ok)}",
        f"- Ingested: {len(ingested)}",
        f"- Warning rows: {len(warned)}",
        f"- Total elapsed seconds: {total_elapsed:.2f}",
        "",
        "| # | Mode | Segment | Return | Ingested | Seconds | Warnings | Output |",
        "| ---: | --- | --- | ---: | --- | ---: | --- | --- |",
    ]
    for row in rows:
        lines.append(
            f"| {row['index']} | {row['mode']} | `{row['segment_id']}` | "
            f"{row['return_code']} | {row['ingested']} | {row['elapsed_seconds']:.2f} | "
            f"{row['warnings'] or ''} | `{row['output_path']}` |"
        )
    path.write_text("\n".join(lines) + "\n", encoding="utf-8")
    return path


def main() -> None:
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8", errors="replace")
    if hasattr(sys.stderr, "reconfigure"):
        sys.stderr.reconfigure(encoding="utf-8", errors="replace")

    parser = argparse.ArgumentParser(description="Run a supervised Hermes extraction batch.")
    parser.add_argument("--warehouse", default=r"A:\SpiritStonesVideoKnowledge")
    parser.add_argument("--targets", required=True)
    parser.add_argument("--mode", choices=["card", "pull"], required=True)
    parser.add_argument("--agent-name", required=True)
    parser.add_argument("--report-dir", required=True, type=Path)
    parser.add_argument("--provider", default="deepseek")
    parser.add_argument("--model", default="deepseek-v4-flash")
    parser.add_argument("--max-turns", type=int, default=4)
    parser.add_argument("--timeout-seconds", type=int, default=900)
    parser.add_argument("--no-ingest", action="store_true")
    args = parser.parse_args()

    args.report_dir.mkdir(parents=True, exist_ok=True)
    targets = read_targets(Path(args.targets))
    if not targets:
        raise SystemExit(f"No targets in {args.targets}")

    rows = []
    jsonl_path = args.report_dir / f"{args.agent_name}_results.jsonl"
    with jsonl_path.open("w", encoding="utf-8") as jsonl:
        for index, segment_id in enumerate(targets, start=1):
            row = run_target(args, segment_id, index, len(targets))
            rows.append(row)
            jsonl.write(json.dumps(row, ensure_ascii=False) + "\n")
            jsonl.flush()
    summary_path = write_summary(args.report_dir, args.agent_name, rows)
    print(f"results={jsonl_path}")
    print(f"summary={summary_path}")


if __name__ == "__main__":
    main()
