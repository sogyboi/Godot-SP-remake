# Signet-Safe Task Summarizer

`tools/signet_task_summarizer.py` turns verifier/runner reports into a short memory payload.

It redacts secret-like strings and avoids dumping raw logs.

```powershell
.\tools\signet_task_summarizer.ps1 --title "Fixed menu touch issue" --report artifacts\task_verifier\latest.json
```

Send directly to Signet:

```powershell
.\tools\signet_task_summarizer.ps1 --remember --report artifacts\task_verifier\latest.json
```
