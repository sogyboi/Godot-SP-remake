# Visual Diff Triage

`tools/visual_diff_triage.py` compares PNG captures and writes JSON, Markdown, HTML, and `diffs/*.png` outputs.

It can compare two PNGs or two directories of matching PNG names.

```powershell
.\tools\visual_diff_triage.ps1 --baseline C:\path\before --current C:\path\after
```

Severity buckets:

- `none`: no changed pixels
- `low`: any changed pixels below `0.001`
- `medium`: changed ratio at least `0.001`
- `high`: changed ratio at least `0.01`

The tool reads matching per-capture `.json` metadata when present to surface target/profile hints.
