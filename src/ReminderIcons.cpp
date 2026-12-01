#include "ReminderIcons.h"

#include <cmath>
#include <cstdint>

namespace wellness {
namespace {
constexpr int kSize = 32;
constexpr int kSamples = 4;

double SegmentDistanceSquared(double x, double y, double x1, double y1,
                              double x2, double y2) {
    const double dx = x2 - x1;
    const double dy = y2 - y1;
    const double squared = dx * dx + dy * dy;
    const double t = squared > 0.0
        ? ( (x - x1) * dx + (y - y1) * dy ) / squared : 0.0;
    const double clamped = t < 0.0 ? 0.0 : (t > 1.0 ? 1.0 : t);
    const double offX = x - (x1 + clamped * dx);
    const double offY = y - (y1 + clamped * dy);
    return offX * offX + offY * offY;
}

bool WaterGlyph(double x, double y) {
    // Simplified filled glass of water with an obvious rim.
    const bool glass = x >= 9.5 && x <= 22.5 && y >= 10.5 && y <= 25.0;
    const bool rim = x >= 8.5 && x <= 23.5 && y >= 9.0 && y <= 11.0;
    const bool fill = x >= 11.5 && x <= 20.5 && y >= 16.5 && y <= 23.5;
    return rim || (glass && (x <= 11.5 || x >= 20.5 || y >= 23.5)) || fill;
}

bool MovementGlyph(double x, double y) {
    // Walking person drawn with short, round-ended strokes.
    const double hx = x - 17.5;
    const double hy = y - 7.5;
    if (hx * hx + hy * hy <= 3.2 * 3.2) return true;
    return SegmentDistanceSquared(x, y, 16.0, 12.5, 14.0, 20.0) <= 1.45 * 1.45 ||
           SegmentDistanceSquared(x, y, 15.5, 15.0, 8.5, 17.0) <= 1.35 * 1.35 ||
           SegmentDistanceSquared(x, y, 15.5, 15.0, 21.5, 17.0) <= 1.35 * 1.35 ||
           SegmentDistanceSquared(x, y, 14.0, 20.0, 8.0, 27.0) <= 1.65 * 1.65 ||
           SegmentDistanceSquared(x, y, 14.0, 20.0, 23.0, 25.5) <= 1.65 * 1.65;
}
}  // namespace

HICON CreateReminderIcon(ReminderKind kind) {
    BITMAPINFO info{};
    info.bmiHeader.biSize = sizeof(BITMAPINFOHEADER);
    info.bmiHeader.biWidth = kSize;
    info.bmiHeader.biHeight = -kSize;  // Top-down 32-bit RGBA-compatible bitmap.
    info.bmiHeader.biPlanes = 1;
    info.bmiHeader.biBitCount = 32;
    info.bmiHeader.biCompression = BI_RGB;

    void* bits = nullptr;
    HBITMAP colour = CreateDIBSection(nullptr, &info, DIB_RGB_COLORS, &bits, nullptr, 0);
    if (!colour || !bits) {
        if (colour) DeleteObject(colour);
        return nullptr;
    }

    const bool water = kind == ReminderKind::Water;
    const unsigned baseR = water ? 25U : 28U;
    const unsigned baseG = water ? 112U : 137U;
    const unsigned baseB = water ? 193U : 96U;
    auto* pixels = static_cast<std::uint32_t*>(bits);

    // Four-by-four subpixel coverage makes 32x32 icons legible without assets.
    for (int y = 0; y < kSize; ++y) {
        for (int x = 0; x < kSize; ++x) {
            unsigned background = 0;
            unsigned glyph = 0;
            for (int sy = 0; sy < kSamples; ++sy) {
                for (int sx = 0; sx < kSamples; ++sx) {
                    const double px = x + (sx + 0.5) / kSamples;
                    const double py = y + (sy + 0.5) / kSamples;
                    const double cx = px - 16.0;
                    const double cy = py - 16.0;
                    if (cx * cx + cy * cy > 14.5 * 14.5) continue;
                    ++background;
                    if (water ? WaterGlyph(px, py) : MovementGlyph(px, py)) ++glyph;
                }
            }
            const unsigned samples = kSamples * kSamples;
            const unsigned a = (255U * background + samples / 2U) / samples;
            // Premultiplied ARGB; all bitmap data written before CreateIconIndirect.
            const unsigned r = (baseR * (background - glyph) + 255U * glyph) / samples;
            const unsigned g = (baseG * (background - glyph) + 255U * glyph) / samples;
            const unsigned b = (baseB * (background - glyph) + 255U * glyph) / samples;
            pixels[y * kSize + x] = (a << 24U) | (r << 16U) | (g << 8U) | b;
        }
    }

    HBITMAP mask = CreateBitmap(kSize, kSize, 1, 1, nullptr);
    if (!mask) {
        DeleteObject(colour);
        return nullptr;
    }
    ICONINFO iconInfo{};
    iconInfo.fIcon = TRUE;
    iconInfo.hbmMask = mask;
    iconInfo.hbmColor = colour;
    HICON icon = CreateIconIndirect(&iconInfo);
    DeleteObject(mask);
    DeleteObject(colour);
    return icon;
}

}  // namespace wellness
