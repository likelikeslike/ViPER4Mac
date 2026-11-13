"""Convert ViPER4Mac v1 presets to schema 2.1 raw values.

Run as:

    uv run --no-project python tools/convert_preset.py preset.json
    uv run --no-project python tools/convert_preset.py --out converted.json preset.json
    uv run --no-project python tools/convert_preset.py --out converted_dir/ preset_dir/
"""

from __future__ import annotations

import argparse
import json
import math
import sys
import time
from pathlib import Path
from typing import Any

MULTIBAND_COMPRESSOR_BAND_COUNT = 5
DYNAMIC_EQ_BAND_CAPACITY = 10

FORBIDDEN_KEYS = {"mode", "fxType", "isHeadphone", "fx_type"}
REQUIRED_TOP_LEVEL_KEYS = {
    "schemaVersion",
    "name",
    "createdAt",
    "masterLimiter",
    "playbackGainControl",
    "lufs",
    "fetCompressor",
    "multibandCompressor",
    "ddc",
    "spectrumExtension",
    "equalizer",
    "dynamicEq",
    "convolver",
    "fieldSurround",
    "diffSurround",
    "stereoImager",
    "headphoneSurround",
    "reverb",
    "dynamicSystem",
    "psychoacousticBass",
    "bass",
    "bassMono",
    "clarity",
    "cure",
    "tubeSimulator",
    "analogX",
    "speakerCorrection",
}

RANGES: dict[tuple[str, str], tuple[float, float]] = {
    ("masterLimiter", "threshold"): (0.3, 1.0),
    ("masterLimiter", "outputVolume"): (0.01, 2.0),
    ("masterLimiter", "channelPan"): (-1.0, 1.0),
    ("playbackGainControl", "strength"): (0.5, 3.0),
    ("playbackGainControl", "maxGain"): (1.0, 10.0),
    ("playbackGainControl", "outputThreshold"): (0.3, 1.0),
    ("lufs", "target"): (-24.0, -8.0),
    ("lufs", "maxGain"): (0.0, 12.0),
    ("lufs", "speed"): (0, 2),
    ("fetCompressor", "threshold"): (-48 * (math.log(10.0) / 20.0), 0.0),
    ("fetCompressor", "ratio"): (-2.0, 0.0),
    ("fetCompressor", "knee"): (0.0, 12 * (math.log(10.0) / 20.0)),
    ("fetCompressor", "kneeMulti"): (0.0, 4.0),
    ("fetCompressor", "gain"): (0.0, 24 * (math.log(10.0) / 20.0)),
    ("fetCompressor", "attack"): (0.001, 0.1),
    ("fetCompressor", "maxAttack"): (0.001, 0.1),
    ("fetCompressor", "release"): (0.005, 0.5),
    ("fetCompressor", "maxRelease"): (0.005, 0.5),
    ("fetCompressor", "crest"): (0.005, 0.3),
    ("fetCompressor", "adapt"): (1.0, 16.0),
    ("multibandCompressor", "crossovers"): (30, 16000),
    ("multibandCompressor", "thresholds"): (-48 * (math.log(10.0) / 20.0), 0.0),
    ("multibandCompressor", "ratios"): (-2.0, 0.0),
    ("multibandCompressor", "gains"): (0.0, 24 * (math.log(10.0) / 20.0)),
    ("multibandCompressor", "knees"): (0.0, 12 * (math.log(10.0) / 20.0)),
    ("multibandCompressor", "kneeMultis"): (0.0, 4.0),
    ("multibandCompressor", "attacks"): (0.001, 0.1),
    ("multibandCompressor", "maxAttacks"): (0.001, 0.1),
    ("multibandCompressor", "releases"): (0.005, 0.5),
    ("multibandCompressor", "maxReleases"): (0.005, 0.5),
    ("multibandCompressor", "crests"): (0.005, 0.3),
    ("multibandCompressor", "adapts"): (1.0, 16.0),
    ("spectrumExtension", "strength"): (2200, 8200),
    ("spectrumExtension", "exciter"): (0.0, 6.0),
    ("equalizer", "bands"): (-12.0, 12.0),
    ("dynamicEq", "freqs"): (20, 20000),
    ("dynamicEq", "qs"): (0.5, 8.0),
    ("dynamicEq", "gains"): (-12.0, 12.0),
    ("dynamicEq", "thresholds"): (-80.0, 0.0),
    ("dynamicEq", "attacks"): (1.0, 100.0),
    ("dynamicEq", "releases"): (10.0, 500.0),
    ("convolver", "crossChannel"): (0.0, 1.0),
    ("fieldSurround", "widening"): (0.0, 8.0),
    ("fieldSurround", "midImage"): (1.0, 2.0),
    ("fieldSurround", "depth"): (200, 950),
    ("diffSurround", "delay"): (1.0, 20.0),
    ("diffSurround", "wetDryMix"): (0.0, 1.0),
    ("diffSurround", "lpCutoff"): (0, 20000),
    ("stereoImager", "lowWidth"): (0.0, 2.0),
    ("stereoImager", "midWidth"): (0.0, 2.0),
    ("stereoImager", "highWidth"): (0.0, 2.0),
    ("stereoImager", "lowCrossover"): (80, 400),
    ("stereoImager", "highCrossover"): (2000, 8000),
    ("headphoneSurround", "quality"): (0, 4),
    ("reverb", "roomSize"): (0.0, 1.0),
    ("reverb", "width"): (0.0, 1.0),
    ("reverb", "damp"): (0.0, 1.0),
    ("reverb", "wet"): (0.0, 1.0),
    ("reverb", "dry"): (0.0, 1.0),
    ("dynamicSystem", "strength"): (0.0, 1.0),
    ("dynamicSystem", "xLow"): (0, 2400),
    ("dynamicSystem", "xHigh"): (0, 12000),
    ("dynamicSystem", "yLow"): (0, 200),
    ("dynamicSystem", "yHigh"): (0, 300),
    ("dynamicSystem", "sideGainLow"): (0.0, 1.0),
    ("dynamicSystem", "sideGainHigh"): (0.0, 1.0),
    ("psychoacousticBass", "cutoff"): (60, 150),
    ("psychoacousticBass", "intensity"): (0.0, 1.0),
    ("psychoacousticBass", "harmonicOrder"): (2, 5),
    ("psychoacousticBass", "originalLevel"): (0.0, 1.0),
    ("bass", "frequency"): (15, 150),
    ("bass", "gain"): (0.5, 10.0),
    ("bassMono", "frequency"): (15, 150),
    ("bassMono", "gain"): (0.5, 10.0),
    ("clarity", "gain"): (0.0, 4.5),
}

LOG_GAIN_PER_DB = math.log(10.0) / 20.0
V21_SCHEMA_VERSION = 2.1

V1_GROUPS = {
    "output": "masterLimiter",
    "agc": "playbackGainControl",
    "fet": "fetCompressor",
    "mbc": "multibandCompressor",
    "dynEq": "dynamicEq",
    "stereoImg": "stereoImager",
    "lufs": "lufs",
    "psychoBass": "psychoacousticBass",
    "ddc": "ddc",
    "vse": "spectrumExtension",
    "eq": "equalizer",
    "convolver": "convolver",
    "fieldSurround": "fieldSurround",
    "diffSurround": "diffSurround",
    "vhe": "headphoneSurround",
    "reverb": "reverb",
    "dynamicSystem": "dynamicSystem",
    "bass": "bass",
    "clarity": "clarity",
    "tube": "tubeSimulator",
    "cure": "cure",
    "analogX": "analogX",
    "speakerCorrection": "speakerCorrection",
}

V1_FIELDS = {
    ("output", "volume"): "outputVolume",
    ("output", "pan"): "channelPan",
    ("output", "limiter"): "threshold",
    ("fet", "autoKnee"): "kneeAuto",
    ("fet", "autoGain"): "gainAuto",
    ("fet", "autoAttack"): "attackAuto",
    ("fet", "autoRelease"): "releaseAuto",
    ("mbc", "autoKnees"): "kneeAutos",
    ("mbc", "autoGains"): "gainAutos",
    ("mbc", "autoAttacks"): "attackAutos",
    ("mbc", "autoReleases"): "releaseAutos",
    ("ddc", "filePath"): "device",
    ("vse", "bark"): "strength",
    ("vse", "barkReconstruct"): "exciter",
    ("convolver", "kernelPath"): "kernelFile",
    ("reverb", "roomWidth"): "width",
    ("reverb", "dampening"): "damp",
    ("cure", "strength"): "crossfeedPreset",
}

V1_BASS_MONO_FIELDS = {
    "monoEnabled": "enable",
    "monoMode": "mode",
    "monoFrequency": "frequency",
    "monoGain": "gain",
    "monoAntiPop": "antiPop",
}

V1_GROUP_FIELDS = {
    "diffSurround": "delay enabled lpCutoff reverse wetDryMix",
    "mbc": "adapts attacks autoAttacks autoGains autoKnees autoReleases bandEnables crests crossovers enabled gains kneeMultis knees maxAttacks maxReleases noClips ratios releases thresholds",
    "lufs": "enabled maxGain speed target",
    "clarity": "enabled gain mode",
    "dynamicSystem": "device enabled sideGainHigh sideGainLow strength xHigh xLow yHigh yLow",
    "psychoBass": "cutoff enabled harmonicOrder intensity originalLevel",
    "convolver": "crossChannel enabled kernelPath",
    "fet": "adapt attack autoAttack autoGain autoKnee autoRelease crest enabled gain knee kneeMulti maxAttack maxRelease noClip ratio release threshold",
    "vse": "bark barkReconstruct enabled",
    "fieldSurround": "depth enabled midImage widening",
    "vhe": "enabled quality",
    "tube": "enabled",
    "speakerCorrection": "enabled",
    "eq": "bandCount bands bandsMap enabled",
    "agc": "enabled maxGain outputThreshold strength",
    "bass": "antiPop enabled frequency gain mode monoAntiPop monoEnabled monoFrequency monoGain monoMode",
    "output": "limiter pan volume",
    "analogX": "enabled mode",
    "cure": "enabled strength",
    "ddc": "enabled filePath",
    "dynEq": "attacks bandCount enabled filterTypes freqs gains qs releases thresholds",
    "reverb": "dampening dry enabled roomSize roomWidth wet",
    "stereoImg": "enabled highCrossover highWidth lowCrossover lowWidth midWidth",
}


def _clamp_value(value: Any, lo: float, hi: float) -> Any:
    if isinstance(value, bool) or not isinstance(value, (int, float)):
        return value
    return max(lo, min(hi, value))


def _clamp_ranges(preset: dict[str, Any]) -> dict[str, Any]:
    for (group, field), (lo, hi) in RANGES.items():
        grp = preset.get(group)
        if not isinstance(grp, dict) or field not in grp:
            continue
        val = grp[field]
        if isinstance(val, list):
            grp[field] = [_clamp_value(x, lo, hi) for x in val]
        else:
            grp[field] = _clamp_value(val, lo, hi)
    return preset


def _number(value: Any, default: float = 0.0) -> float:
    if isinstance(value, bool):
        return default
    try:
        return float(value)
    except (TypeError, ValueError):
        return default


def _convert_field(
    data: dict[str, Any],
    group: str,
    field: str,
    convert: Any,
) -> None:
    grp = data.get(group)
    if not isinstance(grp, dict) or field not in grp:
        return
    grp[field] = convert(grp[field])


def _convert_list_field(
    data: dict[str, Any],
    group: str,
    field: str,
    convert: Any,
) -> None:
    grp = data.get(group)
    if not isinstance(grp, dict) or not isinstance(grp.get(field), list):
        return
    grp[field] = [convert(x) for x in grp[field]]


def _percent_to_scale(value: Any) -> float:
    return _number(value) / 100.0


def _tenths_to_float(value: Any) -> float:
    return _number(value) / 10.0


def _db_to_compressor_raw(value: Any) -> float:
    return _number(value) * LOG_GAIN_PER_DB


def _ratio_to_raw(value: Any) -> float:
    return -_number(value) / 100.0


def _knee_multi_to_raw(value: Any) -> float:
    return _number(value) / 25.0


def _ms_to_seconds(value: Any) -> float:
    return _number(value) / 1000.0


def _adapt_to_seconds(value: Any) -> float:
    return math.pow(4.0, _number(value) / 100.0)


def _bass_frequency_to_raw(value: Any) -> int:
    return int(_number(value) + 15)


def _field_surround_mid_image_to_raw(value: Any) -> float:
    return 1.0 + _number(value) / 10.0


def _field_surround_depth_to_raw(value: Any) -> int:
    return int(_number(value) * 75.0 + 200.0)


def _spectrum_exciter_to_raw(value: Any) -> float:
    return _number(value) * 0.056


def _convert_encoded_values(v21: dict[str, Any]) -> dict[str, Any]:

    for field in ("threshold", "outputVolume"):
        _convert_field(v21, "masterLimiter", field, _percent_to_scale)
    _convert_field(v21, "masterLimiter", "channelPan", _percent_to_scale)

    for field in ("strength", "maxGain", "outputThreshold"):
        _convert_field(v21, "playbackGainControl", field, _percent_to_scale)

    _convert_field(v21, "lufs", "target", lambda v: -_tenths_to_float(v))
    _convert_field(v21, "lufs", "maxGain", _tenths_to_float)

    for field in ("threshold", "knee", "gain"):
        _convert_field(v21, "fetCompressor", field, _db_to_compressor_raw)
    _convert_field(v21, "fetCompressor", "ratio", _ratio_to_raw)
    _convert_field(v21, "fetCompressor", "kneeMulti", _knee_multi_to_raw)
    for field in ("attack", "maxAttack", "release", "maxRelease", "crest"):
        _convert_field(v21, "fetCompressor", field, _ms_to_seconds)
    _convert_field(v21, "fetCompressor", "adapt", _adapt_to_seconds)

    for field in ("thresholds", "gains", "knees"):
        _convert_list_field(v21, "multibandCompressor", field, _db_to_compressor_raw)
    _convert_list_field(v21, "multibandCompressor", "ratios", _ratio_to_raw)
    _convert_list_field(v21, "multibandCompressor", "kneeMultis", _knee_multi_to_raw)
    for field in ("attacks", "maxAttacks", "releases", "maxReleases", "crests"):
        _convert_list_field(v21, "multibandCompressor", field, _ms_to_seconds)
    _convert_list_field(v21, "multibandCompressor", "adapts", _adapt_to_seconds)

    _convert_field(v21, "spectrumExtension", "exciter", _spectrum_exciter_to_raw)

    _convert_list_field(v21, "dynamicEq", "qs", _percent_to_scale)
    for field in ("gains", "thresholds"):
        _convert_list_field(v21, "dynamicEq", field, _tenths_to_float)

    _convert_field(v21, "convolver", "crossChannel", _percent_to_scale)
    _convert_field(v21, "fieldSurround", "midImage", _field_surround_mid_image_to_raw)
    _convert_field(v21, "fieldSurround", "depth", _field_surround_depth_to_raw)

    _convert_field(v21, "diffSurround", "wetDryMix", _percent_to_scale)

    for field in ("lowWidth", "midWidth", "highWidth"):
        _convert_field(v21, "stereoImager", field, _percent_to_scale)

    for field in ("roomSize", "width"):
        _convert_field(v21, "reverb", field, _tenths_to_float)
    # v1.1 sends dampening directly; its DSP divides the value by 100.
    _convert_field(v21, "reverb", "damp", _percent_to_scale)
    for field in ("wet", "dry"):
        _convert_field(v21, "reverb", field, _percent_to_scale)

    _convert_field(v21, "dynamicSystem", "strength", _percent_to_scale)
    for field in ("sideGainLow", "sideGainHigh"):
        _convert_field(v21, "dynamicSystem", field, _percent_to_scale)

    for field in ("intensity", "originalLevel"):
        _convert_field(v21, "psychoacousticBass", field, _percent_to_scale)

    _convert_field(v21, "bass", "frequency", _bass_frequency_to_raw)
    _convert_field(v21, "bass", "gain", _percent_to_scale)
    _convert_field(v21, "bassMono", "frequency", _bass_frequency_to_raw)
    _convert_field(v21, "bassMono", "gain", _percent_to_scale)
    _convert_field(v21, "clarity", "gain", _percent_to_scale)

    return _clamp_ranges(v21)


def convert_preset(v1: dict[str, Any]) -> dict[str, Any]:
    if "schemaVersion" in v1:
        raise ValueError("expected a v1.1 preset without schemaVersion")
    missing = set(V1_GROUPS) - set(v1)
    if missing:
        raise ValueError(f"v1 preset missing groups: {sorted(missing)}")
    unknown = set(v1) - set(V1_GROUPS) - {"mode", "name", "createdAt", "updatedAt"}
    if unknown:
        raise ValueError(f"unsupported v1 groups: {sorted(unknown)}")

    name = v1.get("name", "")
    created_at = v1.get("createdAt", int(time.time() * 1000))
    if not isinstance(name, str):
        name = str(name)
    if not isinstance(created_at, int):
        created_at = int(created_at)
    converted: dict[str, Any] = {
        "schemaVersion": V21_SCHEMA_VERSION,
        "name": name,
        "createdAt": created_at,
        "tubeSimulator": {"model": 0, "drive": 0.5, "mix": 0.3},
        "bassMono": {},
    }
    if "updatedAt" in v1:
        converted["updatedAt"] = v1["updatedAt"]
    for source_group, target_group in V1_GROUPS.items():
        fields = v1[source_group]
        if not isinstance(fields, dict):
            raise TypeError(f"{source_group} must be a JSON object")
        expected = set(V1_GROUP_FIELDS[source_group].split())
        if set(fields) != expected:
            raise ValueError(
                f"invalid v1 fields in {source_group}: "
                f"missing {sorted(expected - set(fields))}, "
                f"unsupported {sorted(set(fields) - expected)}"
            )
        target = converted.setdefault(target_group, {})
        for field, value in fields.items():
            if source_group == "eq" and field == "bandsMap":
                continue
            if source_group == "bass" and field in V1_BASS_MONO_FIELDS:
                converted["bassMono"][V1_BASS_MONO_FIELDS[field]] = value
                continue
            target_field = V1_FIELDS.get(
                (source_group, field), "enable" if field == "enabled" else field
            )
            target[target_field] = value
    return _convert_encoded_values(converted)


def validate_v21(v21: dict[str, Any]) -> None:
    missing = REQUIRED_TOP_LEVEL_KEYS - set(v21.keys())
    if missing:
        raise ValueError(f"v2.1 output missing keys: {sorted(missing)}")
    if v21["schemaVersion"] != V21_SCHEMA_VERSION:
        raise ValueError(
            f"schemaVersion must be {V21_SCHEMA_VERSION}, got {v21['schemaVersion']!r}"
        )

    forbidden_top = FORBIDDEN_KEYS & set(v21.keys())
    if forbidden_top:
        raise ValueError(
            f"v2.1 output contains forbidden top-level keys: {sorted(forbidden_top)}"
        )

    mbc = v21["multibandCompressor"]
    n = MULTIBAND_COMPRESSOR_BAND_COUNT
    for field in (
        "bandEnables",
        "thresholds",
        "ratios",
        "gains",
        "knees",
        "kneeMultis",
        "attacks",
        "maxAttacks",
        "releases",
        "maxReleases",
        "crests",
        "adapts",
        "kneeAutos",
        "gainAutos",
        "attackAutos",
        "releaseAutos",
        "noClips",
    ):
        if len(mbc[field]) != n:
            raise ValueError(
                f"multibandCompressor.{field} must have {n} entries, got {len(mbc[field])}"
            )
    if len(mbc["crossovers"]) != n - 1:
        raise ValueError(
            f"multibandCompressor.crossovers must have {n - 1} entries, "
            f"got {len(mbc['crossovers'])}"
        )

    dyn = v21["dynamicEq"]
    band_count = dyn["bandCount"]
    if not 1 <= band_count <= DYNAMIC_EQ_BAND_CAPACITY:
        raise ValueError(
            f"dynamicEq.bandCount must be 1..{DYNAMIC_EQ_BAND_CAPACITY}, got {band_count}"
        )
    for field in (
        "freqs",
        "qs",
        "gains",
        "thresholds",
        "attacks",
        "releases",
        "filterTypes",
    ):
        if len(dyn[field]) != band_count:
            raise ValueError(
                f"dynamicEq.{field} must have bandCount ({band_count}) entries, "
                f"got {len(dyn[field])}"
            )

    sc = v21["speakerCorrection"]
    if set(sc.keys()) != {"enable"}:
        raise ValueError(
            f"speakerCorrection must contain only 'enable' (SCHEMA.md §6.2), "
            f"got keys {sorted(sc.keys())}"
        )


def _read_input(source: str) -> dict[str, Any]:
    if source == "-":
        data = json.loads(sys.stdin.read())
    else:
        with open(source, "r", encoding="utf-8") as fh:
            data = json.load(fh)
    if not isinstance(data, dict):
        raise TypeError("preset must be a JSON object")
    return data


def _write_output(target: str, v21: dict[str, Any], pretty: bool) -> None:
    indent = 2 if pretty else None
    separators = (",", ": ") if pretty else (",", ":")
    payload = json.dumps(v21, indent=indent, separators=separators, ensure_ascii=False)
    if target == "-":
        sys.stdout.write(payload)
        if pretty:
            sys.stdout.write("\n")
        return
    with open(target, "w", encoding="utf-8") as fh:
        fh.write(payload)
        if pretty:
            fh.write("\n")


def _convert_path(input_path: Path, output_path: Path, pretty: bool) -> None:
    data = _read_input(str(input_path))
    v21 = convert_preset(data)
    if not v21.get("name"):
        v21["name"] = input_path.stem
    validate_v21(v21)
    _write_output(str(output_path), v21, pretty)


def _default_output_for_file(input_path: Path) -> Path:
    return input_path.with_suffix(".v2.1.json")


def _run(args: argparse.Namespace) -> int:
    pretty = args.pretty if args.pretty is not None else True

    if args.input == "-":
        data = _read_input("-")
        v21 = convert_preset(data)
        validate_v21(v21)
        target = args.out if args.out else "-"
        _write_output(target, v21, pretty)
        return 0

    input_path = Path(args.input)
    if not input_path.exists():
        print(f"error: input not found: {input_path}", file=sys.stderr)
        return 2

    if input_path.is_file():
        if args.out:
            output_path = Path(args.out)
            if output_path.is_dir() or str(args.out).endswith(("/", "\\")):
                output_path.mkdir(parents=True, exist_ok=True)
                output_path = output_path / _default_output_for_file(input_path).name
        else:
            output_path = _default_output_for_file(input_path)
        _convert_path(input_path, output_path, pretty)
        print(f"converted: {input_path} -> {output_path}", file=sys.stderr)
        return 0

    if input_path.is_dir():
        if args.out:
            output_dir = Path(args.out)
        else:
            output_dir = input_path / "v2.1"
        output_dir.mkdir(parents=True, exist_ok=True)
        files = sorted(p for p in input_path.glob("*.json") if p.is_file())
        if not files:
            print(f"error: no .json files in directory: {input_path}", file=sys.stderr)
            return 2
        for f in files:
            target = output_dir / f"{f.stem}.v2.1.json"
            _convert_path(f, target, pretty)
            print(f"converted: {f} -> {target}", file=sys.stderr)
        return 0

    print(f"error: unsupported input type: {input_path}", file=sys.stderr)
    return 2


def build_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(
        description="Convert ViPER4Mac v1.1 preset JSON to schema 2.1.",
    )
    parser.add_argument(
        "input",
        help="Input v1 preset path (.json file, directory of .json files, or '-' for stdin).",
    )
    parser.add_argument(
        "--out",
        help=(
            "Output path. For a file input, default is '<input>.v2.1.json'. "
            "For a directory input, default is '<input>/v2.1/'. "
            "Use '-' to write the converted JSON to stdout (only with file/stdin input)."
        ),
    )
    fmt = parser.add_mutually_exclusive_group()
    fmt.add_argument(
        "--pretty",
        dest="pretty",
        action="store_true",
        default=None,
        help="Pretty-print output (default).",
    )
    fmt.add_argument(
        "--compact",
        dest="pretty",
        action="store_false",
        help="Generate minified JSON.",
    )
    return parser


def main(argv: list[str] | None = None) -> int:
    parser = build_parser()
    args = parser.parse_args(argv)
    try:
        return _run(args)
    except (KeyError, OSError, TypeError, ValueError) as error:
        print(f"error: {error}", file=sys.stderr)
        return 2


if __name__ == "__main__":
    raise SystemExit(main())
