#version 460 core
#include <flutter/runtime_effect.glsl>

uniform vec2 uSize;
uniform float uTime;
uniform float uSpentPercentage;

out vec4 fragColor;

void main() {
    vec2 uv = FlutterFragCoord().xy / uSize;

    float waveX = sin(uv.y * 3.5 + uTime * 1.0) * 0.06;
    float waveY = cos(uv.x * 3.5 + uTime * 1.3) * 0.06;
    vec2 distortedUv = uv + vec2(waveX, waveY);

    float dist = distance(distortedUv, vec2(0.5, 0.5));

    vec3 calmColor1 = vec3(0.06, 0.09, 0.16);
    vec3 calmColor2 = vec3(0.09, 0.45, 0.72);

    vec3 warningColor1 = vec3(0.35, 0.08, 0.08);
    vec3 warningColor2 = vec3(0.93, 0.27, 0.27);

    float breachIntensity = clamp(uSpentPercentage, 0.0, 1.2);
    float alertState = smoothstep(0.6, 1.0, breachIntensity);
    
    vec3 color1 = mix(calmColor1, warningColor1, alertState);
    vec3 color2 = mix(calmColor2, warningColor2, alertState);

    float pulse = 0.5 + 0.5 * sin(uTime * (2.0 + alertState * 6.0));
    vec3 finalGlow = mix(color1, color2, pulse * (1.0 - dist));

    float alpha = smoothstep(0.9, 0.1, dist);
    
    fragColor = vec4(finalGlow * alpha, alpha * 0.6);
}
