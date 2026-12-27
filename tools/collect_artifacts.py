"""Collect flashable images from an ESP-IDF build directory and write build-info.json.

Usage: python collect_artifacts.py <build_dir> <dist_dir>

Runs in CI after `idf.py build` and `idf.py merge-bin -o merged.bin`. The layout
(merged.bin, the images under their flasher_args.json paths, build-info.json) is
the one esp32s3-idf-test defines and the esp32-testbench reads. build-info.json
additionally names the app and filesystem images, which the release workflow
publishes as firmware.bin and littlefs.bin for the OTA manifest.
"""
import hashlib
import json
import os
import shutil
import sys

FS_PARTITION = "spiffs"


def md5(path):
    with open(path, "rb") as f:
        return hashlib.md5(f.read()).hexdigest()


def main():
    build_dir, dist_dir = sys.argv[1], sys.argv[2]
    os.makedirs(dist_dir, exist_ok=True)

    with open(os.path.join(build_dir, "flasher_args.json")) as f:
        flasher_args = json.load(f)
    with open(os.path.join(build_dir, "project_description.json")) as f:
        project = json.load(f)

    images = []
    for offset, rel_path in sorted(flasher_args["flash_files"].items(), key=lambda i: int(i[0], 16)):
        dst = os.path.join(dist_dir, rel_path)
        os.makedirs(os.path.dirname(dst) or dist_dir, exist_ok=True)
        shutil.copy2(os.path.join(build_dir, rel_path), dst)
        images.append({"offset": offset, "file": rel_path, "md5": md5(dst)})

    shutil.copy2(os.path.join(build_dir, "flasher_args.json"), os.path.join(dist_dir, "flasher_args.json"))
    shutil.copy2(os.path.join(build_dir, "merged.bin"), os.path.join(dist_dir, "merged.bin"))

    # The ELF is not flashed; it is kept to decode crash backtraces of this build.
    elf = os.path.join(build_dir, project["app_elf"])
    shutil.copy2(elf, os.path.join(dist_dir, project["app_elf"]))

    # Lock file of the managed components, to be committed for reproducible builds.
    if os.path.exists("dependencies.lock"):
        shutil.copy2("dependencies.lock", os.path.join(dist_dir, "dependencies.lock"))

    by_file = {i["file"]: i for i in images}
    app = by_file[flasher_args["app"]["file"]]
    fs = next((i for i in images if os.path.basename(i["file"]) == f"{FS_PARTITION}.bin"), None)
    if fs is None:
        sys.exit(f"no {FS_PARTITION}.bin in flasher_args.json; is littlefs_create_partition_image FLASH_IN_PROJECT?")

    info = {
        "project": project["project_name"],
        "version": project["project_version"],
        "buildNumber": int(os.environ.get("BUILD_NUMBER", "0")),
        "commit": os.environ.get("GITHUB_SHA", ""),
        "idfVersion": project.get("git_revision", ""),
        "target": project["target"],
        "merged": {"offset": "0x0", "file": "merged.bin", "md5": md5(os.path.join(dist_dir, "merged.bin"))},
        "images": images,
        "app": app,
        "filesystem": fs,
    }
    with open(os.path.join(dist_dir, "build-info.json"), "w") as f:
        json.dump(info, f, indent=2)
        f.write("\n")
    print(json.dumps(info, indent=2))


if __name__ == "__main__":
    main()
