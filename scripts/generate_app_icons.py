import os
import json
from PIL import Image

def main():
    root_dir = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    src_path = os.path.join(root_dir, 'fastlane/metadata/android/tr-TR/images/icon.png')
    if not os.path.exists(src_path):
        raise FileNotFoundError(f"Source icon not found at {src_path}")

    src = Image.open(src_path)

    # Prepare solid background RGB image (App Store forbids alpha channel)
    rgb_img = Image.new('RGB', src.size, (7, 19, 6))
    if src.mode in ('RGBA', 'LA'):
        rgb_img.paste(src, mask=src.split()[-1])
    else:
        rgb_img.paste(src)

    # 1. Generate iOS AppIcon.appiconset
    ios_dir = os.path.join(root_dir, 'ios/Runner/Assets.xcassets/AppIcon.appiconset')
    with open(os.path.join(ios_dir, 'Contents.json')) as f:
        contents = json.load(f)

    for item in contents['images']:
        filename = item.get('filename')
        if not filename:
            continue
        size_str = item['size']
        scale_str = item['scale']
        w_pt, h_pt = map(float, size_str.split('x'))
        scale = float(scale_str.replace('x', ''))
        px_w = int(round(w_pt * scale))
        px_h = int(round(h_pt * scale))

        resized = rgb_img.resize((px_w, px_h), Image.Resampling.LANCZOS)
        target_path = os.path.join(ios_dir, filename)
        resized.save(target_path, 'PNG')
        print(f"Generated iOS {filename}: {px_w}x{px_h}")

    # 2. Generate Android mipmap icons
    android_res = os.path.join(root_dir, 'android/app/src/main/res')
    android_sizes = {
        'mipmap-mdpi': 48,
        'mipmap-hdpi': 72,
        'mipmap-xhdpi': 96,
        'mipmap-xxhdpi': 144,
        'mipmap-xxxhdpi': 192,
    }

    for folder, px in android_sizes.items():
        folder_path = os.path.join(android_res, folder)
        if os.path.exists(folder_path):
            resized = src.resize((px, px), Image.Resampling.LANCZOS)
            resized.save(os.path.join(folder_path, 'ic_launcher.png'), 'PNG')
            print(f"Generated Android {folder}/ic_launcher.png: {px}x{px}")

    print("✅ All app icons successfully generated!")

if __name__ == '__main__':
    main()

