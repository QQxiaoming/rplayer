import json
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

from tools.generate_image_data_json import generate as generate_images
from tools.generate_video_data_json import generate as generate_videos


class DataJsonGeneratorTests(unittest.TestCase):
    def test_empty_image_directory_generates_no_media_entries(self):
        with tempfile.TemporaryDirectory() as temp_dir:
            root = Path(temp_dir)
            images = root / "empty"
            images.mkdir()
            output = root / "images.json"

            generate_images(str(images), str(output))

            self.assertEqual(json.loads(output.read_text(encoding="utf-8")), {"list": []})

    def test_image_files_are_case_insensitive_and_deterministic(self):
        with tempfile.TemporaryDirectory() as temp_dir:
            root = Path(temp_dir)
            images = root / "images"
            images.mkdir()
            for name in ("b.PNG", "a.JPG", "ignore.txt"):
                (images / name).touch()
            output = root / "images.json"

            generate_images(str(images), str(output))

            media = json.loads(output.read_text(encoding="utf-8"))["list"]
            self.assertEqual(len(media), 1)
            self.assertEqual(
                [Path(url).name for url in media[0]["path"]],
                ["a.JPG", "b.PNG"],
            )

    def test_single_video_generates_exactly_one_entry(self):
        with tempfile.TemporaryDirectory() as temp_dir:
            root = Path(temp_dir)
            videos = root / "videos"
            videos.mkdir()
            (videos / "only.MP4").touch()
            output = root / "videos.json"

            generate_videos(str(videos), str(output))

            media = json.loads(output.read_text(encoding="utf-8"))["list"]
            self.assertEqual(len(media), 1)
            self.assertEqual(media[0]["type"], "video")
            self.assertTrue(media[0]["path"].endswith("/only.MP4"))

    def test_empty_video_directory_generates_empty_list(self):
        with tempfile.TemporaryDirectory() as temp_dir:
            root = Path(temp_dir)
            videos = root / "videos"
            videos.mkdir()
            output = root / "videos.json"

            generate_videos(str(videos), str(output))

            self.assertEqual(json.loads(output.read_text(encoding="utf-8")), {"list": []})


if __name__ == "__main__":
    unittest.main()
