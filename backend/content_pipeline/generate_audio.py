#!/usr/bin/env python3
"""Generate normalized MP3 audio assets from exported lesson JSONs via edge-tts."""

from __future__ import annotations

import argparse, asyncio, json, os, shutil, sys
from dataclasses import dataclass
from datetime import datetime, timezone
from pathlib import Path
from typing import Any

import edge_tts
from mutagen.mp3 import MP3

DEFAULT_VOICE_A = "en-US-AndrewNeural"
DEFAULT_VOICE_B = "en-US-AvaNeural"
MAX_RETRIES = 3


@dataclass(frozen=True)
class AudioTask:
    filename: str
    rel_path: str
    text: str
    voice: str
    rate: str
    kind: str
    lesson_id: str
    speaker: str


def parse_chapters(spec: str) -> set[int]:
    chapters: set[int] = set()
    for token in (p.strip() for p in spec.split(",") if p.strip()):
        if "-" in token:
            start, end = (int(x) for x in token.split("-", 1))
            if start > end:
                raise ValueError(f"Invalid chapter range: {token}")
            chapters.update(range(start, end + 1))
        else:
            chapters.add(int(token))
    if not chapters:
        raise ValueError(f"Empty chapter spec: {spec}")
    return chapters


def load_lessons(input_dir: Path, lesson_ids: set[str] | None, chapters: set[int] | None) -> list[dict[str, Any]]:
    manifest_path = input_dir / "manifest.json"
    if manifest_path.is_file():
        entries = json.loads(manifest_path.read_text(encoding="utf-8")).get("lessons", [])
        files = [input_dir / e["file"] for e in entries]
    else:
        files = sorted((input_dir / "lessons").glob("*.json"))
    selected: list[dict[str, Any]] = []
    for path in files:
        data = json.loads(path.read_text(encoding="utf-8"))
        if lesson_ids and data["lesson_id"] not in lesson_ids:
            continue
        if chapters and int(data["chapter"]) not in chapters:
            continue
        selected.append(data)
    if lesson_ids:
        found = {d["lesson_id"] for d in selected}
        missing = sorted(lesson_ids - found)
        if missing:
            raise FileNotFoundError(f"Lesson JSON not found: {', '.join(missing)}")
    return selected


def build_tasks(lessons: list[dict[str, Any]], args: argparse.Namespace) -> list[AudioTask]:
    voice_ex = args.voice_ex or args.voice_a
    speaker_ex = "B" if voice_ex == args.voice_b else "A"
    tasks: list[AudioTask] = []
    for lesson in lessons:
        lid, ch_dir = lesson["lesson_id"], f"C{int(lesson['chapter']):02d}"
        for card in lesson.get("flashcards", []):
            fname = card["audio_file"]
            tasks.append(AudioTask(fname, f"{ch_dir}/{fname}", card["word_en"], args.voice_a, args.rate_fc, "flashcard", lid, "A"))
            if args.include_examples:
                ex_name = card.get("example_audio_file") or f"{card['card_id']}_ex.mp3"
                tasks.append(AudioTask(ex_name, f"{ch_dir}/{ex_name}", card["example_en"], voice_ex, args.rate_ex, "flashcard_example", lid, speaker_ex))
        for seg in lesson.get("shadowing", []):
            spk = (seg.get("speaker") or "A").strip().upper()
            voice = args.voice_b if spk == "B" else args.voice_a
            fname = seg["audio_file"]
            tasks.append(AudioTask(fname, f"{ch_dir}/{fname}", seg["text_en"], voice, args.rate_sh, "shadowing", lid, spk))
        para = lesson.get("paragraph")
        if para:
            fname = para["audio_file"]
            tasks.append(AudioTask(fname, f"{ch_dir}/{fname}", para["content_en"], args.voice_a, args.rate_pa, "paragraph", lid, "A"))
    return tasks


async def probe_duration_ms(path: Path, ffprobe_bin: str | None) -> int:
    if ffprobe_bin:
        proc = await asyncio.create_subprocess_exec(
            ffprobe_bin, "-v", "error", "-show_entries", "format=duration",
            "-of", "default=noprint_wrappers=1:nokey=1", str(path),
            stdout=asyncio.subprocess.PIPE, stderr=asyncio.subprocess.PIPE,
        )
        out, _ = await proc.communicate()
        if proc.returncode == 0 and out.strip():
            return round(float(out.decode().strip()) * 1000)
    return round(MP3(str(path)).info.length * 1000)


async def normalize_mp3(src: Path, dst: Path, ffmpeg_bin: str) -> None:
    proc = await asyncio.create_subprocess_exec(
        ffmpeg_bin, "-y", "-v", "error", "-i", str(src),
        "-ac", "1", "-ar", "24000", "-b:a", "48k", "-c:a", "libmp3lame", str(dst),
        stdout=asyncio.subprocess.DEVNULL, stderr=asyncio.subprocess.PIPE,
    )
    _, err = await proc.communicate()
    if proc.returncode != 0:
        raise RuntimeError(f"ffmpeg failed ({proc.returncode}): {err.decode().strip()}")


async def synthesize_one(
    task: AudioTask, out_dir: Path, ffmpeg_bin: str | None, ffprobe_bin: str | None,
    force: bool, sem: asyncio.Semaphore,
) -> tuple[AudioTask, dict[str, Any], bool]:
    final_path = out_dir / task.rel_path
    final_path.parent.mkdir(parents=True, exist_ok=True)
    if not force and final_path.is_file() and final_path.stat().st_size > 0:
        dur = await probe_duration_ms(final_path, ffprobe_bin)
        return task, {
            "path": task.rel_path, "type": task.kind, "lesson_id": task.lesson_id,
            "speaker": task.speaker, "duration_ms": dur, "size_bytes": final_path.stat().st_size,
        }, True

    raw_tmp = final_path.with_suffix(".raw.tmp.mp3")
    norm_tmp = final_path.with_suffix(".norm.tmp.mp3")
    async with sem:
        last_err: Exception | None = None
        for attempt in range(1, MAX_RETRIES + 1):
            try:
                await edge_tts.Communicate(task.text, voice=task.voice, rate=task.rate).save(str(raw_tmp))
                if not raw_tmp.is_file() or raw_tmp.stat().st_size == 0:
                    raise RuntimeError("edge-tts produced empty audio")
                if ffmpeg_bin:
                    await normalize_mp3(raw_tmp, norm_tmp, ffmpeg_bin)
                    raw_tmp.unlink(missing_ok=True)
                    os.replace(norm_tmp, final_path)
                else:
                    os.replace(raw_tmp, final_path)
                size = final_path.stat().st_size
                if size == 0:
                    raise RuntimeError("Final MP3 is 0 bytes")
                dur = await probe_duration_ms(final_path, ffprobe_bin)
                return task, {
                    "path": task.rel_path, "type": task.kind, "lesson_id": task.lesson_id,
                    "speaker": task.speaker, "duration_ms": dur, "size_bytes": size,
                }, False
            except Exception as exc:
                last_err = exc
                raw_tmp.unlink(missing_ok=True)
                norm_tmp.unlink(missing_ok=True)
                if attempt < MAX_RETRIES:
                    await asyncio.sleep(2 ** (attempt - 1))
        raise RuntimeError(f"{task.filename} failed after {MAX_RETRIES} retries: {last_err}")


def save_manifest(
    out_dir: Path, args: argparse.Namespace, ffmpeg_bin: str | None, items: dict[str, dict[str, Any]]
) -> None:
    sorted_items = dict(sorted(items.items()))
    encoding = (
        {"normalized_with_ffmpeg": True, "codec": "mp3", "channels": 1, "sample_rate_hz": 24000, "bitrate_kbps": 48}
        if ffmpeg_bin else {"normalized_with_ffmpeg": False, "codec": "mp3", "source": "edge-tts-raw"}
    )
    payload = {
        "generated_at": datetime.now(timezone.utc).isoformat(),
        "voices": {"voice_a": args.voice_a, "voice_b": args.voice_b, "voice_ex": args.voice_ex or args.voice_a},
        "rates": {
            "flashcard": args.rate_fc, "flashcard_example": args.rate_ex,
            "shadowing": args.rate_sh, "paragraph": args.rate_pa,
        },
        "encoding": encoding,
        "totals": {
            "files": len(sorted_items),
            "size_bytes": sum(v["size_bytes"] for v in sorted_items.values()),
            "duration_ms": sum(v["duration_ms"] for v in sorted_items.values()),
        },
        "items": sorted_items,
    }
    manifest_path = out_dir / "audio_manifest.json"
    manifest_path.write_text(json.dumps(payload, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")


def parse_args() -> argparse.Namespace:
    base_out = Path(__file__).resolve().parent / "output"
    p = argparse.ArgumentParser(description="Generate MP3 audio for exported lessons via edge-tts.")
    p.add_argument("--lessons", default=None, help="Comma-separated Lesson_IDs (e.g. C01_T01_L01,C01_T01_L02)")
    p.add_argument("--chapters", default=None, help="Chapter filter (e.g. 1,2 or 1-10)")
    p.add_argument("--input", default=str(base_out), help="Directory containing manifest.json & lessons/")
    p.add_argument("--out", default=str(base_out / "audio"), help="Output audio directory")
    p.add_argument("--voice-a", default=DEFAULT_VOICE_A)
    p.add_argument("--voice-b", default=DEFAULT_VOICE_B)
    p.add_argument("--voice-ex", default=None, help="Voice for flashcard examples (defaults to --voice-a)")
    p.add_argument("--rate-fc", default="-8%")
    p.add_argument("--rate-ex", default="-3%")
    p.add_argument("--rate-sh", default="-5%")
    p.add_argument("--rate-pa", default="-8%")
    p.add_argument("--include-examples", action="store_true", help="Also generate <card_id>_ex.mp3")
    p.add_argument("--force", action="store_true", help="Regenerate existing non-empty MP3 files")
    p.add_argument("--concurrency", type=int, default=3)
    return p.parse_args()


async def run(args: argparse.Namespace) -> int:
    input_dir, out_dir = Path(args.input).expanduser().resolve(), Path(args.out).expanduser().resolve()
    out_dir.mkdir(parents=True, exist_ok=True)
    lesson_ids = {x.strip() for x in args.lessons.split(",") if x.strip()} if args.lessons else None
    chapters = parse_chapters(args.chapters) if args.chapters else None
    lessons = load_lessons(input_dir, lesson_ids, chapters)
    tasks = build_tasks(lessons, args)
    if not tasks:
        print("No audio tasks matched the filter.")
        return 0

    ffmpeg_bin, ffprobe_bin = shutil.which("ffmpeg"), shutil.which("ffprobe")
    if not ffmpeg_bin:
        print("Warning: ffmpeg not found — saving raw edge-tts MP3 without mono 24kHz/48kbps normalization.")

    manifest_path = out_dir / "audio_manifest.json"
    items: dict[str, dict[str, Any]] = (
        json.loads(manifest_path.read_text(encoding="utf-8")).get("items", {})
        if manifest_path.is_file() else {}
    )
    sem = asyncio.Semaphore(max(1, args.concurrency))
    results = await asyncio.gather(
        *(synthesize_one(t, out_dir, ffmpeg_bin, ffprobe_bin, args.force, sem) for t in tasks),
        return_exceptions=True,
    )
    generated = skipped = 0
    failures: list[str] = []
    for res in results:
        if isinstance(res, Exception):
            failures.append(str(res))
        else:
            task, entry, was_skipped = res
            items[task.filename] = entry
            skipped += int(was_skipped)
            generated += int(not was_skipped)

    save_manifest(out_dir, args, ffmpeg_bin, items)
    print(
        f"Audio complete ({len(lessons)} lessons, {len(tasks)} tasks) -> {out_dir}\n"
        f"Generated: {generated}, Skipped (existing): {skipped}, Failed: {len(failures)}\n"
        f"ffmpeg: {'mono 24000Hz 48kbps' if ffmpeg_bin else 'unavailable (raw edge-tts)'}"
    )
    for err in failures:
        print(f"  ERROR: {err}", file=sys.stderr)
    return 1 if failures else 0


if __name__ == "__main__":
    sys.exit(asyncio.run(run(parse_args())))
