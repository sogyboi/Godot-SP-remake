# Asset/Data Provenance Index

`tools/provenance_index.py` builds:

```text
data/provenance/asset_data_provenance_index.json
artifacts/provenance/asset_data_provenance_report.md
```

It scans current card, monster, face crop, event banner, and quest override data and records runtime paths, source references, missing source/assets, guessed fields, confidence labels, and high-signal findings.

Run:

```powershell
.\tools\provenance_index.ps1
```

This is an index/audit, not a source of gameplay truth. Runtime data and IDA/source pulls still win when they conflict.
