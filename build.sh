#!/bin/bash
set -e

echo "🔨 Building PasteClone..."
cd "$(dirname "$0")"

# Build in release mode
swift build -c release 2>&1

echo "📦 Creating .app bundle..."

# Create .app bundle structure
APP_NAME="PasteClone.app"
APP_DIR="$APP_NAME/Contents"
rm -rf "$APP_NAME"
mkdir -p "$APP_DIR/MacOS"
mkdir -p "$APP_DIR/Resources"

# Copy executable
cp .build/release/PasteClone "$APP_DIR/MacOS/PasteClone"

# Copy Info.plist
cp Info.plist "$APP_DIR/Info.plist"

# Create a simple icon using system tools
# Generate icns from a template
python3 - << 'PYEOF'
import subprocess
import os
import tempfile

# Create a simple icon using sips
icon_dir = tempfile.mkdtemp()
iconset = os.path.join(icon_dir, "AppIcon.iconset")
os.makedirs(iconset, exist_ok=True)

# Create a simple colored square icon using Python
try:
    from PIL import Image, ImageDraw, ImageFont
    
    sizes = [16, 32, 64, 128, 256, 512, 1024]
    for size in sizes:
        img = Image.new('RGBA', (size, size), (0, 0, 0, 0))
        draw = ImageDraw.Draw(img)
        
        # Draw rounded rectangle background
        margin = int(size * 0.1)
        radius = int(size * 0.2)
        
        # Orange gradient-like background
        for y in range(margin, size - margin):
            ratio = (y - margin) / (size - 2 * margin)
            r = int(255 * (1 - ratio * 0.3))
            g = int(140 * (1 - ratio * 0.2))
            b = int(50 + ratio * 20)
            draw.line([(margin, y), (size - margin, y)], fill=(r, g, b, 255))
        
        # Draw clipboard icon
        cx, cy = size // 2, size // 2
        clip_w = int(size * 0.45)
        clip_h = int(size * 0.55)
        clip_x = cx - clip_w // 2
        clip_y = cy - clip_h // 2 + int(size * 0.05)
        
        # Clipboard body
        draw.rounded_rectangle(
            [clip_x, clip_y, clip_x + clip_w, clip_y + clip_h],
            radius=int(size * 0.05),
            fill=(255, 255, 255, 220)
        )
        
        # Clipboard clip
        clip_top_w = int(size * 0.2)
        clip_top_h = int(size * 0.08)
        clip_top_x = cx - clip_top_w // 2
        clip_top_y = clip_y - clip_top_h // 2
        draw.rounded_rectangle(
            [clip_top_x, clip_top_y, clip_top_x + clip_top_w, clip_top_y + clip_top_h],
            radius=int(size * 0.02),
            fill=(200, 200, 200, 255)
        )
        
        # Text lines
        line_margin = int(size * 0.08)
        line_y_start = clip_y + int(clip_h * 0.25)
        for i in range(3):
            ly = line_y_start + i * int(size * 0.1)
            lw = clip_w - 2 * line_margin if i < 2 else int((clip_w - 2 * line_margin) * 0.6)
            draw.rounded_rectangle(
                [clip_x + line_margin, ly, clip_x + line_margin + lw, ly + int(size * 0.04)],
                radius=1,
                fill=(180, 180, 180, 180)
            )
        
        # Save different sizes
        if size == 1024:
            img.save(os.path.join(iconset, "icon_512x512@2x.png"))
        elif size == 512:
            img.save(os.path.join(iconset, "icon_512x512.png"))
            img_2x = img.resize((256, 256), Image.LANCZOS)
            # Also save 256@2x
        
        if size >= 16:
            name_map = {
                16: "icon_16x16.png",
                32: "icon_16x16@2x.png",
                64: "icon_32x32@2x.png",
                128: "icon_128x128.png",
                256: "icon_128x128@2x.png",
                512: "icon_256x256@2x.png",
                1024: "icon_512x512@2x.png"
            }
            if size in name_map:
                img_resized = img.resize((size, size), Image.LANCZOS)
                img_resized.save(os.path.join(iconset, name_map[size]))
    
    # Also create the exact sizes needed
    for target_size, filename in [(32, "icon_32x32.png"), (256, "icon_256x256.png"), (512, "icon_512x512.png")]:
        img = Image.new('RGBA', (target_size, target_size), (0, 0, 0, 0))
        draw = ImageDraw.Draw(img)
        margin = int(target_size * 0.1)
        for y in range(margin, target_size - margin):
            ratio = (y - margin) / (target_size - 2 * margin)
            r = int(255 * (1 - ratio * 0.3))
            g = int(140 * (1 - ratio * 0.2))
            b = int(50 + ratio * 20)
            draw.line([(margin, y), (target_size - margin, y)], fill=(r, g, b, 255))
        img.save(os.path.join(iconset, filename))
    
    # Convert iconset to icns
    subprocess.run(["iconutil", "-c", "icns", iconset, "-o", "PasteClone.app/Contents/Resources/AppIcon.icns"], check=True)
    print("✅ Icon created successfully")
    
except ImportError:
    print("⚠️ PIL not available, skipping icon generation")
except Exception as e:
    print(f"⚠️ Icon generation failed: {e}")

PYEOF

echo "✅ Build complete! PasteClone.app is ready."
echo ""
echo "To run: open PasteClone.app"
echo "Or: ./PasteClone.app/Contents/MacOS/PasteClone"
