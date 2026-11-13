#version 440
// Dither for the blurred card. KWin's blur is drawn at 8 bits per channel,
// so soft gradients behind a see-through card show bands. This adds one or
// two levels of fixed per-pixel noise (a faint light or dark speck on each
// device pixel), which breaks the bands up without visible grain. Clipped
// to the card's rounded rectangle.
// Compiled to dither.frag.qsb by scripts/build-shaders.sh.

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 itemSize;   // px
    float radius;    // px
    float strength;  // alpha of each speck, e.g. 2.5 / 255
};

// Hash without sine (Dave Hoskins): stable white noise per pixel.
float hash12(vec2 p)
{
    vec3 p3 = fract(vec3(p.xyx) * 0.1031);
    p3 += dot(p3, p3.yzx + 33.33);
    return fract((p3.x + p3.y) * p3.z);
}

void main()
{
    vec2 px = qt_TexCoord0 * itemSize;
    vec2 q = abs(px - itemSize * 0.5) - (itemSize * 0.5 - radius);
    float dist = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - radius;
    float inside = clamp(0.5 - dist, 0.0, 1.0);

    float n = hash12(floor(gl_FragCoord.xy));
    float a = strength * inside * qt_Opacity;
    // Premultiplied: white or black at alpha a, so on average it barely
    // shifts the colour underneath.
    fragColor = n > 0.5 ? vec4(a, a, a, a) : vec4(0.0, 0.0, 0.0, a);
}
