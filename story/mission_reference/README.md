# Campaign reference index

These JSON files are a source-preserving reference for the five acts in
`story/kyrven-campaign-script.docx`, generated with
`python3 godot/tools/extract_campaign_reference.py`. Each entry retains its
heading and following paragraphs verbatim (apart from paragraph whitespace).
Branches with the same mission ID remain separate entries. Check for stale
files with `python3 godot/tools/extract_campaign_reference.py --check`.

This is **not playable mission data**. In particular, it does not infer
prerequisites, zones, objective logic, or resolve conflicts between individual
mission fields and the world-tour overrides. It also omits shared rules,
section introductions, gates, and epilogues: consult the original DOCX for
those. The referenced file hash makes changes to the source detectable.
