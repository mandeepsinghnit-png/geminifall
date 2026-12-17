"""Tests for GeminiFall's Gemini-first defaults and CLI wiring."""

from __future__ import annotations

from pathlib import Path

from freefall import cli
from freefall.config import Config


def test_geminifall_config_defaults_are_gemini_first():
    cfg = Config()
    assert cfg.provider == "gemini:gemini-3.8-flash"
    assert cfg.decider == "structured:gemini:gemini-3.5-flash-lite"
    assert cfg.stt == "gemini:gemini-3.5-flash-lite"
    assert cfg.live_provider == "gemini-live:gemini-4-live"
    assert cfg.grounder == "gemini-computer-use:gemini-3.5-flash-lite"
    assert Path(cfg.data_dir).name == ".geminifall"


def test_serve_accepts_live_provider_flag(monkeypatch):
    parser = cli.build_parser()
    args = parser.parse_args(
        ["serve", "--provider", "gemini-computer-use:gemini-4-neon", "--live-provider", "gemini-live:gemini-3.8-live"]
    )
    monkeypatch.setattr("freefall.config.CONFIG_PATHS", [])
    cfg = cli._config_from_args(args)
    assert cfg.provider == "gemini-computer-use:gemini-4-neon"
    assert cfg.live_provider == "gemini-live:gemini-3.8-live"


def test_serve_notes_gemini_key_and_stt_fallback(monkeypatch):
    monkeypatch.setenv("GEMINI_API_KEY", "AIza-synthetic-test-key-000000000000")
    monkeypatch.setenv("FREEFALL_APP_KEYS", "GEMINI_API_KEY")
    monkeypatch.delenv("OPENAI_API_KEY", raising=False)
    cfg = Config(stt="openai:gpt-4o-mini-transcribe")
    notes = cli.serve_notes(cfg)
    assert cfg.stt == "gemini:gemini-3.5-flash-lite"
    assert any("GeminiFall.app (Keychain)" in n for n in notes)


def test_interpreter_line_names_geminifall_bundle(tmp_path):
    brain = tmp_path / "GeminiFall.app" / "Contents" / "Resources" / "brain"
    py = brain / "python"
    py.mkdir(parents=True)
    (brain / "manifest.json").write_text("{}", encoding="utf-8")
    line = cli.interpreter_line(executable=str(py / "bin" / "python3"), prefix=str(py), base_prefix=str(py))
    assert "bundled in GeminiFall.app" in line
