#ifndef SLASH_EFFECT_INCLUDED
#define SLASH_EFFECT_INCLUDED

float glsl_mod(float x, float y) {
    return x - y * floor(x / y);
}

// 乱数
float hash(float2 p) {
    p = frac(p * float2(123.34, 456.21));
    p += dot(p, p + 45.32);
    return frac(p.x * p.y);
}

// ノイズ
float noise(float2 p) {
    float2 i = floor(p);
    float2 f = frac(p);
    f = f * f * (3.0 - 2.0 * f);
    float a = hash(i);
    float b = hash(i + float2(1.0, 0.0));
    float c = hash(i + float2(0.0, 1.0));
    float d = hash(i + float2(1.0, 1.0));
    return lerp(lerp(a, b, f.x), lerp(c, d, f.x), f.y);
}

// フラクショナル・ブラウン運動
float fbm(float2 p) {
    float v = 0.0;
    float a = 0.5;
    float2x2 rot = float2x2(0.866, -0.5, 0.5, 0.866);
    for (int i = 0; i < 5; ++i) {
        v += a * noise(p);
        p = mul(rot, p) * 2.0 + float2(100.0, 100.0);
        a *= 0.5;
    }
    return v;
}

// メイン関数
void ApplySlashEffect_float(
    float2 uv,
    float time,
    float progress,
    float aspect,
    float effectScale,
    float angle,
    float distortPwr,
    float slashFade,
    float coreWidth,
    float glowSpread,
    float3 glowColor,
    float smokeFade,
    float smokeExpand,
    float3 smokeColor1,
    float smokeSize1,
    float3 smokeColor2,
    float smokeSize2,
    out float4 OutColor,
    out float2 OutDistort
) {
    // 空間のセットアップ
    float2 p = uv - 0.5;
    p.x *= aspect;
    p *= effectScale;

    float2 center = float2(0.0, 0.0);
    float2 dir = float2(cos(angle), sin(angle));    // 斬撃の進む向き
    float2 norm = float2(-sin(angle), cos(angle));  // 斬撃に垂直な向き 

    float t = saturate(progress); 
    
    // 各パーツのアニメーション強度
    float slashAnim = smoothstep(0.0, 0.03, t) * (1.0 - smoothstep(0.03, slashFade, t));
    float smokeAnim = smoothstep(0.0, 0.03, t) * (1.0 - smoothstep(0.2, smokeFade, t));
    float smokeSpread = 1.0 + smoothstep(0.0, smokeFade, t) * smokeExpand;

    // 中心線からの距離
    float dist = dot(p - center, norm);
    float absDist = abs(dist);
    float l = dot(p - center, dir);
    float lengthFade = smoothstep(0.9, 0.0, abs(l));

    // 背景歪みの計算
    // レンズ効果を0にする
    // float2 bulge = norm * sign(dist) * (distortPwr / (absDist * 80.0 + 1.0)) * slashAnim; /* ---optional--- */
    float2 bulge = float2(0.0, 0.0);
    
    // 空間の断層ズレ
    float splitDist = distortPwr; 
    float2 slide = dir * sign(dist) * (splitDist * slashAnim);
    
    // 横方向の補正
    slide.x /= aspect;
    
    // 出力はスライド成分のみ
    OutDistort = slide; // + bulge

    // カラーの計算
    // 斬撃の光
    float whiteAura = exp(-absDist * glowSpread); 
    float3 glowAdd = glowColor * whiteAura * slashAnim * lengthFade;
    
    // 黒い芯
    float coreLine = smoothstep(coreWidth, 0.0, absDist);
    float coreBlend = coreLine * slashAnim * lengthFade;

    // 光の上に芯を乗せる
    float3 col = glowAdd;
    col = lerp(col, float3(0.0, 0.0, 0.0), coreBlend);
    float alpha = saturate(length(glowAdd) + coreBlend);

    // 外側へ噴き出す力
    float2 outward = norm * sign(dist);

    // 白煙を被せる
    float smokeMask1 = smoothstep(smokeSize1 * lengthFade * smokeSpread, 0.0, absDist);
    float2 smokeUv1 = p * 4.0;
    smokeUv1 -= outward * t * 3.0; 
    smokeUv1 -= dir * t * 1.0;
    smokeUv1 += fbm(p * 3.0 - time * 0.3) * 1.5;
    float smokeDensity1 = fbm(smokeUv1);
    float erosion1 = t * 0.8; 
    float smokeAlpha1 = smoothstep(0.3 + erosion1, 0.7 + erosion1, smokeDensity1 * smokeMask1) * smokeAnim;
    
    col = lerp(col, smokeColor1, smokeAlpha1);
    alpha = max(alpha, smokeAlpha1);

    // 黒煙を被せる
    float smokeMask2 = smoothstep(smokeSize2 * lengthFade * smokeSpread, 0.0, absDist); 
    float2 smokeUv2 = p * 6.0; 
    smokeUv2 -= outward * t * 1.5; 
    smokeUv2 += dir * t * 0.5; 
    smokeUv2 += fbm(p * 5.0 + time * 0.4) * 2.0; 
    float smokeDensity2 = fbm(smokeUv2);
    float erosion2 = t * 0.6;
    float smokeAlpha2 = smoothstep(0.3 + erosion2, 0.7 + erosion2, smokeDensity2 * smokeMask2) * smokeAnim;
    
    col = lerp(col, smokeColor2, smokeAlpha2);
    alpha = max(alpha, smokeAlpha2);

    OutColor = float4(col, saturate(alpha));
}

#endif