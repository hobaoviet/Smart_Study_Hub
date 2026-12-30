#!/usr/bin/env python3
"""Read-only Google Sheets -> JSON content pipeline with automated QA."""

from __future__ import annotations

import argparse, json, os, re, sys
from collections import defaultdict
from datetime import datetime, timezone
from pathlib import Path
from typing import Any

from google.oauth2 import service_account
from googleapiclient.discovery import build

DEFAULT_SPREADSHEET_ID = "1KCeEcfvd_LE75IvtvPimXjT3yTvdUXM2cYBDPlPoCSY"
DEFAULT_CREDENTIALS = "~/.config/lingokit-sa.json"
SCOPES = ["https://www.googleapis.com/auth/spreadsheets.readonly"]
SCHEMA_VERSION = "1.0"
LESSON_ID_RE = re.compile(r"^C(\d{2})_")
CHAPTER_TABS = {
    1: "Ch01_Greetings_Intro", 2: "Ch02_Numbers_Time_Dates",
    3: "Ch03_Morning_Routine", 4: "Ch04_Evening_Routine",
    5: "Ch05_Family_Relatives", 6: "Ch06_Home_Dorm_Living",
    7: "Ch07_Food_Dining_Out", 8: "Ch08_Shopping_Money",
    9: "Ch09_Directions_Transport", 10: "Ch10_Hobbies_Weekends",
}
REQUIRED = {
    "lesson": ("Lesson_ID", "Subtopic_No", "Subtopic_EN", "Subtopic_VI", "Lesson_No", "Lesson_Title_EN", "Lesson_Title_VI", "Status"),
    "flashcards": ("Card_ID", "Lesson_ID", "Word_EN", "IPA", "POS", "Meaning_VI", "Example_EN", "Example_VI", "Audio_File"),
    "shadowing": ("Sentence_ID", "Lesson_ID", "Order", "Speaker", "Text_EN", "Text_VI", "Pronunciation_Tip", "Audio_File"),
    "paragraphs": ("Para_ID", "Lesson_ID", "Title_EN", "Content_EN", "Content_VI", "Key_Note", "Word_Count", "Audio_File"),
}


def issue(kind: str, section: str, lid: str, item_id: str, msg: str) -> dict[str, str]:
    return {"type": kind, "section": section, "lesson_id": lid, "item_id": item_id, "message": msg}


def parse_chapters(spec: str) -> list[int]:
    chapters: set[int] = set()
    for token in (p.strip() for p in spec.split(",") if p.strip()):
        if "-" in token:
            start, end = (int(x) for x in token.split("-", 1))
            if start > end:
                raise ValueError(f"Invalid chapter range: {token}")
            chapters.update(range(start, end + 1))
        else:
            chapters.add(int(token))
    if not chapters or any(ch not in CHAPTER_TABS for ch in chapters):
        raise ValueError(f"Chapters must be within 1..10, got: {spec}")
    return sorted(chapters)


def resolve_credentials(cli_path: str | None) -> Path:
    raw = cli_path or os.environ.get("GOOGLE_APPLICATION_CREDENTIALS") or DEFAULT_CREDENTIALS
    path = Path(raw).expanduser().resolve()
    if not path.is_file():
        raise FileNotFoundError(f"Credentials file not found: {path}")
    return path


def parse_int(val: str) -> int | None:
    s = (val or "").strip()
    return int(s) if s.lstrip("-").isdigit() else None


def rows_to_dicts(values: list[list[str]]) -> list[dict[str, str]]:
    if not values:
        return []
    headers = [h.strip() for h in values[0]]
    out: list[dict[str, str]] = []
    for row in values[1:]:
        if any(c.strip() for c in row):
            padded = row + [""] * max(0, len(headers) - len(row))
            out.append({headers[i]: padded[i].strip() for i in range(len(headers))})
    return out


def fetch_sheets(spreadsheet_id: str, creds_path: Path, chapters: list[int]) -> dict[str, list[dict[str, str]]]:
    creds = service_account.Credentials.from_service_account_file(str(creds_path), scopes=SCOPES)
    service = build("sheets", "v4", credentials=creds, cache_discovery=False)
    tab_ranges = [(CHAPTER_TABS[ch], f"{CHAPTER_TABS[ch]}!A:H") for ch in chapters] + [
        ("Data_Flashcards", "Data_Flashcards!A:I"),
        ("Data_Shadowing", "Data_Shadowing!A:H"),
        ("Data_Paragraphs", "Data_Paragraphs!A:H"),
    ]
    resp = service.spreadsheets().values().batchGet(
        spreadsheetId=spreadsheet_id, ranges=[r for _, r in tab_ranges]
    ).execute()
    vr = resp.get("valueRanges", [])
    return {tab: rows_to_dicts(vr[i].get("values", [])) for i, (tab, _) in enumerate(tab_ranges)}


def check_item(
    row: dict[str, str], section: str, lid: str, item_id: str,
    errors: list[dict[str, Any]], check_audio: bool = True,
) -> None:
    missing = [f for f in REQUIRED[section] if not row.get(f, "").strip()]
    if missing:
        errors.append(issue("missing_required_field", section, lid, item_id, f"Empty: {', '.join(missing)}"))
    audio = row.get("Audio_File", "")
    if check_audio and item_id and audio and audio != f"{item_id}.mp3":
        errors.append(issue("audio_mismatch", section, lid, item_id, f"Expected '{item_id}.mp3', got '{audio}'"))


def build_lessons(
    sheet_data: dict[str, list[dict[str, str]]], chapters: list[int], errors: list[dict[str, Any]]
) -> tuple[list[dict[str, Any]], set[str]]:
    lessons, seen = [], set()
    for ch in chapters:
        tab = CHAPTER_TABS[ch]
        for r in sheet_data.get(tab, []):
            lid = r.get("Lesson_ID", "")
            check_item(r, "lesson", lid, lid, errors, check_audio=False)
            if lid in seen:
                errors.append(issue("duplicate_lesson_id", "lesson", lid, lid, f"Duplicate in {tab}"))
                continue
            seen.add(lid)
            lessons.append({
                "lesson_id": lid, "chapter": ch, "lesson_no": parse_int(r.get("Lesson_No", "")) or 0,
                "subtopic": {
                    "no": parse_int(r.get("Subtopic_No", "")) or 0,
                    "en": r.get("Subtopic_EN", ""), "vi": r.get("Subtopic_VI", ""),
                },
                "title_en": r.get("Lesson_Title_EN", ""), "title_vi": r.get("Lesson_Title_VI", ""),
                "status": r.get("Status", ""),
            })
    return lessons, seen


def group_rows(
    rows: list[dict[str, str]], selected: set[int], valid_ids: set[str],
    id_col: str, section: str, errors: list[dict[str, Any]],
) -> dict[str, list[dict[str, str]]]:
    grouped: dict[str, list[dict[str, str]]] = defaultdict(list)
    for r in rows:
        lid, item_id = r.get("Lesson_ID", ""), r.get(id_col, "")
        m = LESSON_ID_RE.match(lid)
        if not m:
            errors.append(issue("orphan_row", section, lid, item_id, f"Malformed Lesson_ID '{lid}'"))
        elif int(m.group(1)) not in selected:
            continue
        elif lid not in valid_ids:
            errors.append(issue("orphan_row", section, lid, item_id, f"Unknown Lesson_ID '{lid}'"))
        else:
            grouped[lid].append(r)
    return grouped


def process_flashcards(lid: str, rows: list[dict[str, str]], errors: list[dict[str, Any]]) -> list[dict[str, Any]]:
    if len(rows) != 10:
        errors.append(issue("count_mismatch", "flashcards", lid, lid, f"Expected 10, found {len(rows)}"))
    cards = []
    for r in rows:
        cid = r.get("Card_ID", "")
        check_item(r, "flashcards", lid, cid, errors)
        ex_audio = r.get("Example_Audio_File", "") or (f"{cid}_ex.mp3" if cid else "")
        if cid and ex_audio != f"{cid}_ex.mp3":
            errors.append(issue("audio_mismatch", "flashcards", lid, cid, f"Expected '{cid}_ex.mp3', got '{ex_audio}'"))
        cards.append({
            "card_id": cid, "word_en": r.get("Word_EN", ""), "ipa": r.get("IPA", ""),
            "pos": r.get("POS", ""), "meaning_vi": r.get("Meaning_VI", ""),
            "example_en": r.get("Example_EN", ""), "example_vi": r.get("Example_VI", ""),
            "audio_file": r.get("Audio_File", ""), "example_audio_file": ex_audio,
        })
    return cards


def process_shadowing(lid: str, rows: list[dict[str, str]], errors: list[dict[str, Any]]) -> list[dict[str, Any]]:
    if len(rows) != 6:
        errors.append(issue("count_mismatch", "shadowing", lid, lid, f"Expected 6, found {len(rows)}"))
    items = []
    for r in rows:
        sid, order = r.get("Sentence_ID", ""), parse_int(r.get("Order", ""))
        check_item(r, "shadowing", lid, sid, errors)
        if order is None:
            errors.append(issue("invalid_order", "shadowing", lid, sid, f"Non-integer Order '{r.get('Order', '')}'"))
        items.append({
            "sentence_id": sid, "order": order if order is not None else 0,
            "speaker": r.get("Speaker", ""), "text_en": r.get("Text_EN", ""),
            "text_vi": r.get("Text_VI", ""), "pronunciation_tip": r.get("Pronunciation_Tip", ""),
            "audio_file": r.get("Audio_File", ""),
        })
    items.sort(key=lambda x: x["order"])
    if [x["order"] for x in items] != [1, 2, 3, 4, 5, 6]:
        errors.append(issue("order_sequence", "shadowing", lid, lid, f"Expected [1..6], got {[x['order'] for x in items]}"))
    return items


def process_paragraph(
    lid: str, rows: list[dict[str, str]], errors: list[dict[str, Any]], warnings: list[dict[str, Any]]
) -> dict[str, Any] | None:
    if len(rows) != 1:
        errors.append(issue("count_mismatch", "paragraphs", lid, lid, f"Expected 1, found {len(rows)}"))
        if not rows:
            return None
    r = rows[0]
    pid, content_en = r.get("Para_ID", ""), r.get("Content_EN", "")
    check_item(r, "paragraphs", lid, pid, errors)
    actual_wc, stored_wc = len(content_en.split()), parse_int(r.get("Word_Count", ""))
    if stored_wc != actual_wc:
        warnings.append(issue("word_count_mismatch", "paragraphs", lid, pid, f"Stored={stored_wc}, actual={actual_wc}"))
    if not (35 <= actual_wc <= 45):
        warnings.append(issue("word_count_out_of_range", "paragraphs", lid, pid, f"Actual={actual_wc} outside 35..45"))
    return {
        "para_id": pid, "title_en": r.get("Title_EN", ""), "content_en": content_en,
        "content_vi": r.get("Content_VI", ""), "key_note": r.get("Key_Note", ""),
        "word_count": stored_wc if stored_wc is not None else actual_wc, "audio_file": r.get("Audio_File", ""),
    }


def find_duplicates(lessons: list[dict[str, Any]]) -> list[dict[str, Any]]:
    seen: dict[str, list[dict[str, str]]] = defaultdict(list)
    for l in lessons:
        for c in l["flashcards"]:
            norm = c["word_en"].strip().lower()
            if norm:
                seen[norm].append({"lesson_id": l["lesson_id"], "card_id": c["card_id"], "word_en": c["word_en"]})
    dups = [{"word_en": w, "count": len(occ), "occurrences": occ} for w, occ in seen.items() if len(occ) > 1]
    return sorted(dups, key=lambda d: (-d["count"], d["word_en"]))


def write_outputs(out_dir: Path, chapters: list[int], lessons: list[dict[str, Any]], report: dict[str, Any]) -> None:
    def dump(path: Path, data: Any) -> None:
        path.write_text(json.dumps(data, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")

    lessons_dir = out_dir / "lessons"
    lessons_dir.mkdir(parents=True, exist_ok=True)
    for stale in lessons_dir.glob("*.json"):
        stale.unlink()
    index = []
    for l in lessons:
        rel = f"lessons/{l['lesson_id']}.json"
        dump(out_dir / rel, l)
        index.append({
            "lesson_id": l["lesson_id"], "chapter": l["chapter"], "lesson_no": l["lesson_no"],
            "subtopic": l["subtopic"], "title_en": l["title_en"], "title_vi": l["title_vi"],
            "status": l["status"], "file": rel,
            "counts": {"flashcards": len(l["flashcards"]), "shadowing": len(l["shadowing"]), "paragraphs": int(l["paragraph"] is not None)},
        })
    dump(out_dir / "manifest.json", {
        "schema_version": SCHEMA_VERSION, "exported_at": report["validated_at"],
        "audio_dir": "audio", "chapters_exported": chapters, "totals": report["totals"], "lessons": index,
    })
    dump(out_dir / "validation_report.json", report)


def parse_args() -> argparse.Namespace:
    p = argparse.ArgumentParser(description="Export LingoKit Google Sheets data to JSON.")
    p.add_argument("--chapters", default="1,2", help="Chapters (e.g. 1,2 or 1-10)")
    p.add_argument("--spreadsheet-id", default=DEFAULT_SPREADSHEET_ID)
    p.add_argument("--credentials", default=None, help="Path to service account JSON")
    p.add_argument("--out", default=str(Path(__file__).resolve().parent / "output"))
    p.add_argument("--strict", action="store_true", help="Exit non-zero on critical errors")
    return p.parse_args()


def main() -> int:
    args = parse_args()
    chapters, out_dir = parse_chapters(args.chapters), Path(args.out).expanduser().resolve()
    sheet_data = fetch_sheets(args.spreadsheet_id, resolve_credentials(args.credentials), chapters)
    errors, warnings = [], []
    lessons, valid_ids = build_lessons(sheet_data, chapters, errors)
    selected = set(chapters)
    fc = group_rows(sheet_data["Data_Flashcards"], selected, valid_ids, "Card_ID", "flashcards", errors)
    sh = group_rows(sheet_data["Data_Shadowing"], selected, valid_ids, "Sentence_ID", "shadowing", errors)
    pa = group_rows(sheet_data["Data_Paragraphs"], selected, valid_ids, "Para_ID", "paragraphs", errors)
    for l in lessons:
        lid = l["lesson_id"]
        l["flashcards"] = process_flashcards(lid, fc.get(lid, []), errors)
        l["shadowing"] = process_shadowing(lid, sh.get(lid, []), errors)
        l["paragraph"] = process_paragraph(lid, pa.get(lid, []), errors, warnings)
    duplicates = find_duplicates(lessons)
    totals = {
        "lessons": len(lessons), "flashcards": sum(len(l["flashcards"]) for l in lessons),
        "shadowing": sum(len(l["shadowing"]) for l in lessons),
        "paragraphs": sum(1 for l in lessons if l["paragraph"] is not None),
    }
    report = {
        "schema_version": SCHEMA_VERSION, "validated_at": datetime.now(timezone.utc).isoformat(),
        "chapters_exported": chapters, "totals": totals,
        "summary": {
            "error_count": len(errors), "warning_count": len(warnings),
            "duplicate_word_count": len(duplicates),
            "orphan_count": sum(1 for e in errors if e["type"] == "orphan_row"), "passed": not errors,
        },
        "errors": errors, "warnings": warnings, "duplicates": duplicates,
    }
    write_outputs(out_dir, chapters, lessons, report)
    print(
        f"Exported chapters {chapters} -> {out_dir}\n"
        f"Totals: {totals['lessons']} lessons, {totals['flashcards']} flashcards, "
        f"{totals['shadowing']} shadowing, {totals['paragraphs']} paragraphs\n"
        f"QA: {len(errors)} errors, {len(warnings)} warnings, {len(duplicates)} duplicate word_en"
    )
    return 1 if (args.strict and errors) else 0


if __name__ == "__main__":
    sys.exit(main())
