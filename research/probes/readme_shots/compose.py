"""Frames raw screenshots in Xcode's simulator device bezels."""
import sys
from pathlib import Path

import pymupdf
from PIL import Image

CHROME = Path("/Library/Developer/DeviceKit/Chrome")
TYPES = Path("/Library/Developer/CoreSimulator/Profiles/DeviceTypes")
DEVICES = {
    "pro": ("phone11", "iPhone 18 Pro", "4E5532ED-1470-47D1-BDF4-7AA90C26957A", (402, 874), (17, 17)),
    "duo": ("phone15", "iPhone Duo", "1C896A2B-F0D7-405C-8D0F-66E4B80AD044", (466, 678), (26, 14)),
}


def render(pdf: Path, size: tuple[int, int]) -> Image.Image:
    page = pymupdf.open(pdf)[0]
    matrix = pymupdf.Matrix(size[0] / page.rect.width, size[1] / page.rect.height)
    pix = page.get_pixmap(matrix=matrix, alpha=True)
    return Image.frombytes("RGBA", (pix.width, pix.height), pix.samples).resize(size)


def frame(device: str, shot: Path, out: Path, crop: float | None = None, margin: int = 80) -> None:
    chrome, kind, mask, points, offset = DEVICES[device]
    screen = Image.open(shot).convert("RGBA")
    scale = screen.width / points[0]
    bezel_pdf = CHROME / f"{chrome}.devicechrome/Contents/Resources/PhoneComposite.pdf"
    page = pymupdf.open(bezel_pdf)[0]
    size = (round(page.rect.width * scale), round(page.rect.height * scale))
    bezel = render(bezel_pdf, size)
    alpha = render(TYPES / f"{kind}.simdevicetype/Contents/Resources/{mask}.pdf", screen.size).getchannel("A")
    device_image = bezel.copy()
    device_image.paste(screen, (round(offset[0] * scale), round(offset[1] * scale)), alpha)
    if crop:
        device_image = device_image.crop((0, 0, device_image.width, round(device_image.height * crop)))
    canvas = Image.new("RGBA", (device_image.width + 2 * margin, device_image.height + (margin if crop else 2 * margin)), (0, 0, 0, 0))
    canvas.alpha_composite(device_image, (margin, margin))
    canvas.save(out)
    print(out.name, canvas.size)


if __name__ == "__main__":
    raw, out = Path(sys.argv[1]), Path(sys.argv[2])
    out.mkdir(parents=True, exist_ok=True)
    frame("pro", raw / "pro-chat.png", out / "iphone-chat-title.png", crop=.42)
    frame("pro", raw / "pro-chat-edge.png", out / "iphone-edge-blur.png")
    frame("pro", raw / "pro-refresh-160.png", out / "iphone-island-refresh.png", crop=.42)
    duo = raw / "duo-sim-chat.png"
    frame("duo", duo if duo.exists() else raw / "duo-chat.png", out / "duo-chat.png")
    for name in ("hero-lens", "hero-morph"):
        Image.open(raw / f"{name}.png").convert("RGB").save(out / f"{name}.png")
        print(name)


def frame_video(device: str, frames: Path, out: Path, crop: float | None = None, margin: int = 60, height: int = 1440) -> None:
    """Frames numbered screenshots in a bezel over white and encodes them."""
    import subprocess
    import tempfile

    chrome, kind, mask, points, offset = DEVICES[device]
    shots = sorted(frames.glob("*.png"))
    first = Image.open(shots[0])
    scale = first.width / points[0]
    bezel_pdf = CHROME / f"{chrome}.devicechrome/Contents/Resources/PhoneComposite.pdf"
    page = pymupdf.open(bezel_pdf)[0]
    size = (round(page.rect.width * scale), round(page.rect.height * scale))
    bezel = render(bezel_pdf, size)
    alpha = render(TYPES / f"{kind}.simdevicetype/Contents/Resources/{mask}.pdf", first.size).getchannel("A")
    origin = (round(offset[0] * scale), round(offset[1] * scale))
    visible = round(size[1] * crop) if crop else size[1]
    with tempfile.TemporaryDirectory() as work:
        for index, shot in enumerate(shots):
            device_image = bezel.copy()
            device_image.paste(Image.open(shot).convert("RGBA"), origin, alpha)
            canvas = Image.new("RGBA", (size[0] + 2 * margin, visible + (margin if crop else 2 * margin)), (255, 255, 255, 255))
            canvas.alpha_composite(device_image.crop((0, 0, size[0], visible)), (margin, margin))
            canvas.convert("RGB").save(Path(work) / f"{index:05d}.png")
        subprocess.run(
            ["ffmpeg", "-y", "-loglevel", "error", "-framerate", "60", "-i", f"{work}/%05d.png",
             "-vf", f"scale=-2:{height}:flags=lanczos", "-c:v", "libx264", "-preset", "slow", "-crf", "16",
             "-pix_fmt", "yuv420p", "-movflags", "+faststart", str(out)],
            check=True,
        )
    print(out.name)
