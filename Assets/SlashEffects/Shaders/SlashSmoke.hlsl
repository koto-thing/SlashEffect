#ifndef SLASH_SMOKE_INCLUDED
#define SLASH_SMOKE_INCLUDED

float hash_smoke(float2 p) {
    p = frac(p * float2(123.34, 456.21));
    p += dot(p, p + 45.32);
    return frac(p.x * p.y);
}

float noise_smoke(float2 p) {
    float2 i = floor(p);
    float2 f = frac(p);
    float2 u = f * f * (3.0 - 2.0 * f);
    return lerp(lerp(hash_smoke(i + float2(0.0, 0.0)), hash_smoke(i + float2(1.0, 0.0)), u.x),
                lerp(hash_smoke(i + float2(0.0, 1.0)), hash_smoke(i + float2(1.0, 1.0)), u.x), u.y);
}

float fbm_smoke(float2 p) {
    float v = 0.0;
    float a = 0.5;
    float2 shift = float2(100.0, 100.0);
    for (int i = 0; i < 6; ++i) {
        v += a * noise_smoke(p);
        p = float2(1.6 * p.x + 1.2 * p.y, -1.2 * p.x + 1.6 * p.y) + shift;
        a *= 0.5;
    }
    return v;
}

// メイン関数
void ApplySmokeEffect_float(
    float2 uv,
    float time,
    float progress,
    float aspect,
    float3 smokeColor,
    float density,
    out float4 OutColor
) {
    // 座標のセットアップ
    float2 st = (uv - 0.5) * float2(aspect, 1.0);
    float t = saturate(progress);

    // 半径のアニメーション
    float max_r_out = 0.45;
    float max_r_in = max_r_out * 1.2;

    float t_expand_end = 0.3;
    float t_erase_start = 0.4;
    float t_erase_end = 0.8;

    // 外側の広がり
    float expandProgress = saturate(t / t_expand_end);
    float easeOutExpand = 1.0 - pow(1.0 - expandProgress, 3.0);
    float r_out = easeOutExpand * max_r_out;

    // 内側からの消失
    float eraseProgress = saturate((t - t_erase_start) / (t_erase_end - t_erase_start));
    float easeInErase = pow(eraseProgress, 2.0);
    float r_in = easeInErase * max_r_in;

    // 墨らしい滲みの歪み
    float angle = atan2(st.y, st.x);
    // 放射状のギザギザと全体的な歪み
    float radialNoise = fbm_smoke(float2(angle * 8.0, time * 0.5)) * 0.1;
    float distortionNoise = fbm_smoke(st * 10.0 - time * 0.2) * 0.15;
    
    float baseDist = length(st);
    // 距離に対してノイズを付加
    float distorted_d = baseDist + distortionNoise * baseDist + radialNoise * baseDist;

    // マスク生成
    float edgeSmoothness = 0.08;
    float outerMask = 1.0 - smoothstep(r_out, r_out + edgeSmoothness, distorted_d);
    float innerMask = smoothstep(r_in - edgeSmoothness, r_in, distorted_d);
    float ringMask = outerMask * innerMask;

    // 墨の質感ディテール
    float inkDetail = fbm_smoke(st * 18.0 + time * 0.3); 
    float macroDetail = fbm_smoke(st * 6.0 - time * 0.2);
    float combinedDetail = lerp(macroDetail, inkDetail, 0.5);
    float inkDensity = smoothstep(0.2, 0.8, combinedDetail);

    // 最終アルファ
    // 墨の塊感を出すため、最低不透明度を担保
    float finalAlpha = ringMask * lerp(0.6, 1.0, inkDensity) * density;
    
    // 全体のフェードアウト
    float globalFade = 1.0 - smoothstep(0.7, 1.0, t);
    finalAlpha *= globalFade;

    OutColor = float4(smokeColor, saturate(finalAlpha));
}

#endif