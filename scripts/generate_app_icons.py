#!/usr/bin/env python3
import os
from PIL import Image

def generate_icons():
    source_path = 'assets/images/club_connect_logo.png'
    if not os.path.exists(source_path):
        print(f"Error: {source_path} not found")
        return

    logo = Image.open(source_path).convert('RGBA')

    # Remove outer white background so foreground layer is completely transparent outside the emblem
    pixels = logo.load()
    w, h = logo.size
    for y in range(h):
        for x in range(w):
            r, g, b, a = pixels[x, y]
            if r > 240 and g > 240 and b > 240:
                pixels[x, y] = (255, 255, 255, 0)

    # Crop tightly to the emblem bounding box
    bbox = logo.getbbox()
    artwork = logo.crop(bbox)
    art_w, art_h = artwork.size

    master_size = 1024
    # Safe zone for adaptive icons: 50% of canvas ensures WCE text and outer CC edges stay inside the 66% (72dp) circular mask
    target_size = int(master_size * 0.50)
    scale = target_size / max(art_w, art_h)
    new_w = int(art_w * scale)
    new_h = int(art_h * scale)
    artwork_resized = artwork.resize((new_w, new_h), Image.Resampling.LANCZOS)

    offset_x = (master_size - new_w) // 2
    offset_y = (master_size - new_h) // 2

    # 1. Master icon (solid white background with centered emblem) for legacy & iOS
    master_icon = Image.new('RGBA', (master_size, master_size), (255, 255, 255, 255))
    master_icon.paste(artwork_resized, (offset_x, offset_y), artwork_resized)

    # 2. Foreground for Android adaptive icon (100% transparent background)
    fg_icon = Image.new('RGBA', (master_size, master_size), (0, 0, 0, 0))
    fg_icon.paste(artwork_resized, (offset_x, offset_y), artwork_resized)

    # -------------------------------------------------------------
    # 1. iOS App Icons
    # -------------------------------------------------------------
    ios_dir = 'ios/Runner/Assets.xcassets/AppIcon.appiconset'
    os.makedirs(ios_dir, exist_ok=True)
    
    ios_sizes = {
        'Icon-App-20x20@1x.png': 20,
        'Icon-App-20x20@2x.png': 40,
        'Icon-App-20x20@3x.png': 60,
        'Icon-App-29x29@1x.png': 29,
        'Icon-App-29x29@2x.png': 58,
        'Icon-App-29x29@3x.png': 87,
        'Icon-App-40x40@1x.png': 40,
        'Icon-App-40x40@2x.png': 80,
        'Icon-App-40x40@3x.png': 120,
        'Icon-App-60x60@2x.png': 120,
        'Icon-App-60x60@3x.png': 180,
        'Icon-App-76x76@1x.png': 76,
        'Icon-App-76x76@2x.png': 152,
        'Icon-App-83.5x83.5@2x.png': 167,
        'Icon-App-1024x1024@1x.png': 1024,
    }

    for filename, sz in ios_sizes.items():
        out_img = master_icon.resize((sz, sz), Image.Resampling.LANCZOS)
        out_img.save(os.path.join(ios_dir, filename))
        print(f"Generated iOS: {filename} ({sz}x{sz})")

    # -------------------------------------------------------------
    # 2. Android App Icons
    # -------------------------------------------------------------
    android_sizes = {
        'mipmap-mdpi': 48,
        'mipmap-hdpi': 72,
        'mipmap-xhdpi': 96,
        'mipmap-xxhdpi': 144,
        'mipmap-xxxhdpi': 192,
    }

    for folder, sz in android_sizes.items():
        folder_path = os.path.join('android/app/src/main/res', folder)
        os.makedirs(folder_path, exist_ok=True)
        
        # Standard launcher icon (with white tile)
        out_img = master_icon.resize((sz, sz), Image.Resampling.LANCZOS)
        out_img.save(os.path.join(folder_path, 'ic_launcher.png'))
        out_img.save(os.path.join(folder_path, 'ic_launcher_round.png'))
        
        # Adaptive foreground
        fg_out = fg_icon.resize((sz, sz), Image.Resampling.LANCZOS)
        fg_out.save(os.path.join(folder_path, 'ic_launcher_foreground.png'))
        print(f"Generated Android {folder}: {sz}x{sz}")

    # Also save master foreground to drawable for backward compatibility
    drawable_path = 'android/app/src/main/res/drawable'
    os.makedirs(drawable_path, exist_ok=True)
    fg_icon.resize((512, 512), Image.Resampling.LANCZOS).save(os.path.join(drawable_path, 'ic_launcher_foreground.png'))
    print("Generated Android drawable/ic_launcher_foreground.png (512x512)")

    # -------------------------------------------------------------
    # Android 12+ Splash Screen Icons (288dp canvas, 160dp viewport)
    # -------------------------------------------------------------
    splash_scales = {
        'drawable-mdpi': (288, 120),
        'drawable-hdpi': (432, 180),
        'drawable-xhdpi': (576, 240),
        'drawable-xxhdpi': (864, 360),
        'drawable-xxxhdpi': (1152, 480),
    }

    for folder, (canvas_dim, art_dim) in splash_scales.items():
        splash_dir = os.path.join('android/app/src/main/res', folder)
        os.makedirs(splash_dir, exist_ok=True)

        sc = art_dim / max(art_w, art_h)
        aw = int(art_w * sc)
        ah = int(art_h * sc)
        art_scaled = artwork.resize((aw, ah), Image.Resampling.LANCZOS)

        splash_img = Image.new('RGBA', (canvas_dim, canvas_dim), (0, 0, 0, 0))
        ox = (canvas_dim - aw) // 2
        oy = (canvas_dim - ah) // 2
        splash_img.paste(art_scaled, (ox, oy), art_scaled)
        splash_img.save(os.path.join(splash_dir, 'splash_icon.png'))
        print(f"Generated Android {folder}/splash_icon.png ({canvas_dim}x{canvas_dim})")

    # Fallback in res/drawable
    splash_fb = Image.new('RGBA', (288, 288), (0, 0, 0, 0))
    sc_fb = 120 / max(art_w, art_h)
    aw_fb = int(art_w * sc_fb)
    ah_fb = int(art_h * sc_fb)
    art_fb = artwork.resize((aw_fb, ah_fb), Image.Resampling.LANCZOS)
    splash_fb.paste(art_fb, ((288 - aw_fb) // 2, (288 - ah_fb) // 2), art_fb)
    splash_fb.save(os.path.join(drawable_path, 'splash_icon.png'))
    print("Generated Android drawable/splash_icon.png (fallback 288x288)")

    # -------------------------------------------------------------
    # 3. Web Icons & Favicon
    # -------------------------------------------------------------
    web_dir = 'web/icons'
    os.makedirs(web_dir, exist_ok=True)

    master_icon.resize((32, 32), Image.Resampling.LANCZOS).save('web/favicon.png')
    master_icon.resize((192, 192), Image.Resampling.LANCZOS).save(os.path.join(web_dir, 'Icon-192.png'))
    master_icon.resize((512, 512), Image.Resampling.LANCZOS).save(os.path.join(web_dir, 'Icon-512.png'))
    master_icon.resize((192, 192), Image.Resampling.LANCZOS).save(os.path.join(web_dir, 'Icon-maskable-192.png'))
    master_icon.resize((512, 512), Image.Resampling.LANCZOS).save(os.path.join(web_dir, 'Icon-maskable-512.png'))
    print("Generated Web Favicon and PWA icons")

    print("\nSUCCESS: All launcher icons generated successfully!")

if __name__ == '__main__':
    generate_icons()
