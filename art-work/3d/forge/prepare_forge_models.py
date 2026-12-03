#!/usr/bin/env python3
"""将仓库已有免费商用/授权 3D 模型整理为锻造界面运行时资产（不修改原始网格、骨骼或 UV）。
仅对 4 把高精度武器的内嵌 2K 贴图降采样至 512px 以适配像素视口并控制包体体积。
"""
import hashlib
import json
import os
import shutil
import struct
import subprocess
import tempfile
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
OUT_DIR = ROOT / "game" / "forge" / "art" / "models"


def sha256_file(path: Path) -> str:
    h = hashlib.sha256()
    with path.open("rb") as f:
        for chunk in iter(lambda: f.read(65536), b""):
            h.update(chunk)
    return h.hexdigest()


def resize_glb_images(src: Path, dst: Path, max_dim: int = 512) -> None:
    raw = src.read_bytes()
    magic, version, _total_len = struct.unpack_from("<4sII", raw, 0)
    assert magic == b"glTF" and version == 2
    json_len, json_type = struct.unpack_from("<II", raw, 12)
    assert json_type == 0x4E4F534A
    gltf = json.loads(raw[20 : 20 + json_len].decode("utf-8"))

    bin_offset = 20 + json_len
    bin_len, bin_type = struct.unpack_from("<II", raw, bin_offset)
    assert bin_type == 0x004E4942
    bin_data = raw[bin_offset + 8 : bin_offset + 8 + bin_len]

    buffer_views = gltf.get("bufferViews", [])
    image_bv_map = {}
    for img in gltf.get("images", []):
        if "bufferView" in img:
            image_bv_map[img["bufferView"]] = img.get("mimeType", "image/jpeg")

    new_bin = bytearray()
    with tempfile.TemporaryDirectory() as tmpdir:
        tmp = Path(tmpdir)
        for idx, bv in enumerate(buffer_views):
            offset = bv.get("byteOffset", 0)
            length = bv["byteLength"]
            chunk = bytes(bin_data[offset : offset + length])

            if idx in image_bv_map:
                mime = image_bv_map[idx]
                ext = ".png" if "png" in mime else ".jpg"
                in_file = tmp / f"img_{idx}{ext}"
                in_file.write_bytes(chunk)
                subprocess.run(
                    ["sips", "-Z", str(max_dim), str(in_file)],
                    stdout=subprocess.DEVNULL,
                    stderr=subprocess.DEVNULL,
                    check=True,
                )
                chunk = in_file.read_bytes()

            while len(new_bin) % 4 != 0:
                new_bin.append(0)
            bv["byteOffset"] = len(new_bin)
            bv["byteLength"] = len(chunk)
            new_bin.extend(chunk)

    while len(new_bin) % 4 != 0:
        new_bin.append(0)
    if gltf.get("buffers"):
        gltf["buffers"][0]["byteLength"] = len(new_bin)

    json_bytes = json.dumps(gltf, separators=(",", ":")).encode("utf-8")
    while len(json_bytes) % 4 != 0:
        json_bytes += b" "

    total_len = 12 + 8 + len(json_bytes) + 8 + len(new_bin)
    out = bytearray()
    out.extend(struct.pack("<4sII", b"glTF", 2, total_len))
    out.extend(struct.pack("<II", len(json_bytes), 0x4E4F534A))
    out.extend(json_bytes)
    out.extend(struct.pack("<II", len(new_bin), 0x004E4942))
    out.extend(new_bin)
    dst.write_bytes(out)


def main() -> None:
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    manifest = []

    # 1. Bruno Simon folio-2025 铁砧 + 锤 + 刀刃（MIT）
    anvil_src = ROOT / "art-library/sources/3d/environments/bruno-folio-2025-anvil/bruno_anvil_grinder.glb"
    anvil_dst = OUT_DIR / "bruno_anvil_grinder.glb"
    shutil.copy2(anvil_src, anvil_dst)
    shutil.copy2(anvil_src.parent / "LICENSE.md", OUT_DIR.parent / "LICENSE_bruno_anvil_MIT.md")
    manifest.append({"id": "bruno_anvil_grinder", "source": str(anvil_src.relative_to(ROOT)), "source_sha256": sha256_file(anvil_src), "output_bytes": anvil_dst.stat().st_size})

    # 2. KayKit Medieval Hexagon Pack 1.0 铁匠炉建筑（CC0 1.0）
    kaykit_zip = ROOT / "art-library/sources/3d/environments/kaykit-medieval-hexagon-1.0/KayKit-Medieval-Hexagon-Pack-1.0.zip"
    with zipfile.ZipFile(kaykit_zip, "r") as zf:
        gltf_raw = zf.read("KayKit-Medieval-Hexagon-Pack-1.0-main/addons/kaykit_medieval_hexagon_pack/Assets/gltf/buildings/red/building_blacksmith_red.gltf")
        bin_raw = zf.read("KayKit-Medieval-Hexagon-Pack-1.0-main/addons/kaykit_medieval_hexagon_pack/Assets/gltf/buildings/red/building_blacksmith_red.bin")
        tex_raw = zf.read("KayKit-Medieval-Hexagon-Pack-1.0-main/addons/kaykit_medieval_hexagon_pack/Textures/hexagons_medieval.png")
        lic_raw = zf.read("KayKit-Medieval-Hexagon-Pack-1.0-main/addons/kaykit_medieval_hexagon_pack/LICENSE.txt")

    gltf_obj = json.loads(gltf_raw.decode("utf-8"))
    for im in gltf_obj.get("images", []):
        im["uri"] = "hexagons_medieval.png"
    for buf in gltf_obj.get("buffers", []):
        buf["uri"] = "building_blacksmith_red.bin"

    (OUT_DIR / "building_blacksmith_red.gltf").write_text(json.dumps(gltf_obj, indent=2), encoding="utf-8")
    (OUT_DIR / "building_blacksmith_red.bin").write_bytes(bin_raw)
    (OUT_DIR / "hexagons_medieval.png").write_bytes(tex_raw)
    (OUT_DIR.parent / "LICENSE_kaykit_CC0.txt").write_bytes(lic_raw)
    manifest.append({"id": "building_blacksmith_red", "source": str(kaykit_zip.relative_to(ROOT)), "source_sha256": sha256_file(kaykit_zip), "output_bytes": len(bin_raw)})

    # 3. 四把已选定武器原模型（512px 贴图派生，网格/UV 零修改）
    weapons = [
        ("weapon_sword", ROOT / "art-library/sources/3d/weapons/sword_claymore_01/historic_medieval_weapon_sword_claymore_01_xiwldii_mid.glb"),
        ("weapon_bow", ROOT / "art-library/sources/3d/weapons/bow_wood_01/historic_medieval_weapon_bow_wood_01_xiwkeab_mid.glb"),
        ("weapon_hammer", ROOT / "art-library/sources/3d/weapons/hammer_02/historic_medieval_weapon_hammer_metal_worn_02_uh1gddpfa_mid.glb"),
        ("weapon_staff", ROOT / "art-work/3d/weapons/root-crystal-staff/staff.glb"),
    ]
    for wid, wsrc in weapons:
        wdst = OUT_DIR / f"{wid}.glb"
        resize_glb_images(wsrc, wdst, 512)
        manifest.append({"id": wid, "source": str(wsrc.relative_to(ROOT)), "source_sha256": sha256_file(wsrc), "output_bytes": wdst.stat().st_size})

    (Path(__file__).parent / "forge_models_manifest.json").write_text(json.dumps(manifest, indent=2, ensure_ascii=False), encoding="utf-8")
    for item in manifest:
        print(f"{item['id']}: {item['output_bytes'] // 1024} KB (sha256={item['source_sha256'][:12]}...)")


if __name__ == "__main__":
    main()
