#ifndef LIGHTING_GLSL
#define LIGHTING_GLSL
#include "/lib/shadows.glsl"
#include "/lib/sky_color.glsl"

uniform int heldBlockLightValue;
uniform int heldBlockLightValue2;

// Luz direta (sol de dia, lua de noite)
vec3 getLightColor() {
    float h = sunHeight();
    #if defined DIM_MERCURY && defined MERCURY_AURORA_SUN
    h = sin(radians(mercurySunElev(cameraPosition.x))); // altura do Sol onde a câmera está
    #endif
    #if defined DIM_ENCELADUS && defined ENCELADUS_TRUE_SUN
    h = enceladusSunDir().y; // altura do Sol que o mod desenha (o fixed_time não muda)
    #endif
    #ifdef DIM_MERCURY
    return vec3(1.0, 0.99, 0.97) * SUN_BRIGHTNESS * MERCURY_SUN * smoothstep(-0.01, 0.02, h);
    #endif
    #ifdef DIM_POCKET
    return vec3(0.0); // bolso (P36): sem Sol nem Lua
    #endif
    #ifdef DIM_ORBIT
    // órbita (P32): Sol fora do ar, branco, com a força do Sol na Lua; some na sombra da Terra
    return vec3(1.0, 0.98, 0.96) * MOON_SUN_BOOST * SUN_BRIGHTNESS * orbitDay();
    #endif
    #ifdef DIM_MOON
    // sol sem atmosfera: branco, sem avermelhar perto do horizonte, e some só quando se põe
    vec3 sunAirless = vec3(1.0, 0.97, 0.93) * MOON_SUN_BOOST;
    #ifdef DIM_JUPITER_MOON
    sunAirless = vec3(0.92, 0.96, 1.0) * JUPITER_SUN;  // 5x mais longe do Sol (1/27 da luz): fraco e um pouco frio
    #elif defined DIM_ENCELADUS
    sunAirless = vec3(1.0) * ENCELADUS_SUN;            // 9,5x mais longe (1/91 da luz): fraco e branco
    #endif
    return sunAirless * SUN_BRIGHTNESS * smoothstep(-0.01, 0.02, h);
    #endif
    #ifdef DIM_TITAN
    {
        // Titã: a névoa espalha o pouco sol que passa: luz fraca, laranja-amarelada, quase toda
        // difusa (vem do céu, em getAmbientColor). Na chuva de metano o sol direto some.
        float dayT = smoothstep(0.0, 0.10, h);
        return vec3(1.0, 0.80, 0.50) * SUN_BRIGHTNESS * TITAN_SUN * dayT * (1.0 - 0.85 * rainStrength);
    }
    #endif
    #ifdef DIM_VENUS
    {
        // Vênus acima das nuvens: sol forte (1,9x), mas espalhado pela névoa; quente no poente
        float dayV = smoothstep(0.0, 0.10, h);
        vec3 sunV = mix(vec3(1.0, 0.62, 0.36), vec3(1.0, 0.95, 0.84), smoothstep(0.05, 0.4, h));
        return sunV * SUN_BRIGHTNESS * VENUS_SUN * dayV;
    }
    #endif
    #ifdef DIM_MARS
    {
        // Marte: sol mais fraco (43% da luz) e um pouco mais quente; perto do horizonte a poeira
        // tira mais luz. Na tempestade o sol quase some. À noite só Fobos e as estrelas: quase nada.
        float dayM = smoothstep(0.0, 0.10, h);
        vec3 sunM = mix(vec3(1.0, 0.62, 0.40), vec3(1.0, 0.90, 0.76), smoothstep(0.05, 0.45, h));
        float storm = marsStorm();
        return sunM * SUN_BRIGHTNESS * MARS_SUN * dayM * (1.0 - 0.9 * storm)
             + vec3(0.30, 0.28, 0.26) * 0.02 * smoothstep(0.0, 0.12, -h);
    }
    #endif
    float day   = smoothstep(0.0, 0.12, h);
    float night = smoothstep(0.0, 0.12, -h);
    vec3 sun  = mix(vec3(1.0, 0.45, 0.2), vec3(1.0, 0.93, 0.82), smoothstep(0.05, 0.4, h)) * SUN_BRIGHTNESS;
    vec3 moon = vec3(0.35, 0.45, 0.75) * 0.12;
    // Super Lua (P39): a luz da lua puxa para o vermelho com o mesmo brilho (a noite continua escura)
    moon = mix(moon, vec3(0.90, 0.25, 0.20) * 0.12, superMoon);
    // Chuva, neve e tempestade fecham o céu: sem luz direta (nem sombras nem brilho do sol/lua
    // na água), sumindo junto com a intensidade da chuva. Biomas nublados guardam 20% de sol.
    // Acima da camada de nuvens o sol volta inteiro.
    float above = aboveClouds();
    float rainW = clamp(rainStrength * (1.0 - above), 0.0, 1.0);
    float overB = clamp(biomeOvercast * OVERCAST_STRENGTH * (1.0 - above), 0.0, 1.0);
    return (sun * day + moon * night) * (1.0 - rainW) * (1.0 - overB * 0.8) * (1.0 + ALT_SUN_BOOST * altitudeFactor());
}

// Luz ambiente = a cor do céu que o observador vê (zênite + horizonte).
// Céu azul deixa a sombra azulada; céu cinza deixa a luz difusa e neutra; no pôr do sol, alaranjada.
vec3 getAmbientColor() {
    #ifdef DIM_ORBIT
    // órbita: não há chão em volta; fora da luz da Terra (somada à parte) só um resto das estrelas
    return vec3(0.0012, 0.0012, 0.0016) * MOON_SHADOW_FILL * AMBIENT_STRENGTH;
    #endif
    #ifdef DIM_POCKET
    return vec3(0.0); // bolso: sem céu (o mod não tem luz do céu lá dentro)
    #endif
    #ifdef DIM_MOON
    // céu preto não ilumina: só um resto de luz rebatida pelas montanhas e crateras em volta
    return vec3(0.0045, 0.0045, 0.0050) * MOON_SHADOW_FILL * AMBIENT_STRENGTH;
    #endif
    vec3 zen = getBiomeSky(normalize(upPosition));
    vec3 h1  = getBiomeSky(mat3(gbufferModelView) * normalize(vec3( 1.0, 0.15,  0.3)));
    vec3 h2  = getBiomeSky(mat3(gbufferModelView) * normalize(vec3(-1.0, 0.15, -0.3)));
    vec3 a = (zen * 0.55 + (h1 + h2) * 0.225) * AMBIENT_SKY_SCALE / rainSkyDim();
    a = max(a, vec3(0.010, 0.013, 0.026)); // piso para noites muito escuras
    #ifdef DIM_VENUS
    a *= 0.8; // o céu de Vênus é muito claro; a luz difusa já vem forte dele
    #endif
    #ifdef DIM_MARS
    // Marte: o céu caramelo é claro, mas o sol é fraco; a poeira dá ~1/3 de luz difusa nas sombras
    a *= 0.45;
    #endif
    #ifdef DIM_TITAN
    // Titã: quase toda a luz é a da névoa laranja, vinda de todos os lados
    a *= TITAN_AMBIENT;
    #endif
    return a * AMBIENT_STRENGTH;
}

// ---------------- Cor da luz de bloco ----------------
// O lightmap do Minecraft só diz QUANTA luz de bloco chega. A COR vem do mapa 3D (shadowcomp.csh):
// rgb = mistura das cores das lâmpadas próximas, a = parte monocromática (sódio de baixa pressão).
uniform int heldItemId;
uniform int heldItemId2;
#ifdef COLORED_LIGHTS_ON
uniform sampler3D floodSamplerA;
uniform sampler3D floodSamplerB;
#endif

#if defined COLORED_LIGHTS_ON && defined DIM_ORBIT
uniform usampler3D voxelSampler; // mapa 3D de blocos (também usado pelas bolas de plasma)
#endif

#ifdef DIM_ORBIT
// Quanto da Terra um ponto enxerga (0..1). A luz do céu do lightmap não serve sozinha: ela atravessa
// o vidro das janelas na vertical e se espalha em volta, então clareava o lado de dentro da estação
// como uma lâmpada em volta do jogador. Aqui 5 raios vão para a Terra (o centro e 4 a 35° dele, só os
// que saem pela frente da face) pelo mapa 3D de blocos da luz colorida; parede opaca corta, vidro deixa
// passar. Sem a luz colorida, só pontos com o céu quase todo aberto (lado de fora) recebem a luz.
float orbitEarthVisible(vec3 feet, vec3 worldN, float skyl) {
    #ifdef COLORED_LIGHTS_ON
    // sem o mapa 3D de verdade (imagem não criada pelo Iris), os raios não acham parede nenhuma
    if (textureSize(voxelSampler, 0) != VOX_SIZE) return smoothstep(0.85, 1.0, skyl);
    vec3 E = orbitEarthDir();
    vec3 T = normalize(cross(vec3(0.0, 1.0, 0.0), E));
    vec3 B = cross(E, T);
    const float c = 0.819, sn = 0.574; // 35°
    vec3 dirs[5] = vec3[5](E, E * c + T * sn, E * c - T * sn, E * c + B * sn, E * c - B * sn);
    bool hasN = dot(worldN, worldN) > 0.01;
    vec3 from = feet + (hasN ? worldN * 0.3 : vec3(0.0));
    vec3 o = fract(cameraPosition) + vec3(VOX_SIZE / 2);
    float sum = 0.0, wsum = 0.0;
    for (int k = 0; k < 5; k++) {
        float w = hasN ? dot(worldN, dirs[k]) : 1.0;
        if (w <= 0.0) continue;
        float vis = 1.0;
        for (int i = 1; i <= 28; i++) {
            ivec3 v = ivec3(floor(from + dirs[k] * (float(i) * 0.7) + o));
            if (any(lessThan(v, ivec3(0))) || any(greaterThanEqual(v, VOX_SIZE))) break; // saiu do mapa: livre
            if (texelFetch(voxelSampler, v, 0).r == 1u) { vis = 0.0; break; }
        }
        sum += w * vis; wsum += w;
    }
    float vis = wsum > 0.0 ? sum / wsum : 0.0;
    // fora do mapa 3D (longe da câmera) volta para a regra do lado de fora
    vec3 uvw = (feet + o) / vec3(VOX_SIZE);
    float inside = float(all(greaterThan(uvw, vec3(0.02))) && all(lessThan(uvw, vec3(0.98))));
    return mix(smoothstep(0.85, 1.0, skyl), vis * smoothstep(0.0, 0.07, skyl), inside);
    #else
    return smoothstep(0.85, 1.0, skyl);
    #endif
}
#endif

#ifdef DYN_LIGHTS_ON
// ---------- Luz das bolas de plasma de fusão e de antimatéria (P22 do mod) ----------
// O shadow.vsh lista as bolas em voo (posição e tipo); o clarão da aniquilação vem do shadowcomp.
// A luz cai como a das tochas (curva de getBlockLight) até o alcance pedido pelo mod e não atravessa
// blocos sólidos: o raio até a bola anda pelo mapa 3D da luz colorida, um passo por bloco.
uniform sampler2D dynLightSampler;
#ifndef DIM_ORBIT
uniform usampler3D voxelSampler;
#endif
#ifdef FLASH_ON
uniform sampler2D flashSampler;
#endif

float dynVisible(vec3 from, vec3 to) {
    vec3 d = to - from;
    float len = length(d);
    int steps = min(int(len * 1.5), 24);
    vec3 o = fract(cameraPosition) + vec3(VOX_SIZE / 2);
    for (int i = 1; i < steps; i++) {
        float t = float(i) / float(steps);
        if (len * (1.0 - t) < 0.9) break; // o bloco onde a bola bateu não conta
        ivec3 v = ivec3(floor(from + d * t + o));
        if (any(lessThan(v, ivec3(0))) || any(greaterThanEqual(v, VOX_SIZE))) break;
        if (texelFetch(voxelSampler, v, 0).r == 1u) return 0.0;
    }
    return 1.0;
}

vec3 dynPointLight(vec3 feet, vec3 worldN, vec3 pos, float range, vec3 color) {
    vec3 d = pos - feet;
    float dist = length(d);
    if (dist >= range) return vec3(0.0);
    float lv = 1.0 - dist / range;
    float nl = dot(worldN, worldN) < 0.01 ? 0.6 : clamp(dot(worldN, d / max(dist, 1e-3)) * 0.8 + 0.2, 0.0, 1.0);
    if (nl <= 0.0) return vec3(0.0);
    float vis = dynVisible(feet + worldN * 0.3, pos);
    return color * (pow(lv, 4.0) * 2.5 + pow(lv, 1.5) * 0.25) * nl * vis;
}

vec3 dynamicLights(vec3 feet, vec3 worldN) {
    vec3 sum = vec3(0.0);
    // Se o Iris não criou as imagens (opção "Luz colorida" invisível para ele), estes samplers leem
    // uma textura qualquer: cada vaga parecia uma bola de plasma colada na câmera, uma luz que
    // acompanhava o jogador. Só lê as listas quando elas têm o tamanho certo.
    if (textureSize(dynLightSampler, 0) != ivec2(DYN_SLOTS, 1) || textureSize(voxelSampler, 0) != VOX_SIZE) return sum;
    for (int i = 0; i < DYN_SLOTS; i++) {
        vec4 b = texelFetch(dynLightSampler, ivec2(i, 0), 0);
        if (b.w < 0.5) break;
        if (b.w < 1.5)      sum += dynPointLight(feet, worldN, b.xyz, FUSION_BOLT_RANGE, toLinear(FUSION_BOLT_COLOR) * 1.3) * PROJECTILE_LIGHT_STRENGTH;
        else if (b.w < 2.5) sum += dynPointLight(feet, worldN, b.xyz, ANTIMATTER_ORB_RANGE, toLinear(ANTIMATTER_ORB_COLOR) * 1.6) * PROJECTILE_LIGHT_STRENGTH;
        else if (b.w < 3.5) sum += dynPointLight(feet, worldN, b.xyz, MUZZLE_FLASH_RANGE, toLinear(MUZZLE_FLASH_COLOR) * 1.5) * PROJECTILE_LIGHT_STRENGTH;
        else if (b.w < 4.5) sum += dynPointLight(feet, worldN, b.xyz, MINER_LAMP_RANGE, toLinear(lightSourceColor(10202).rgb) * 0.9);
        else {
            // bichos (P35): um corpo pode cair em mais de uma vaga; a vaga com outra do mesmo tipo a menos
            // de 3 blocos antes dela não acende de novo (senão a medusa brilharia o dobro numa divisa)
            bool dup = false;
            for (int j = 0; j < i; j++) {
                vec4 o = texelFetch(dynLightSampler, ivec2(j, 0), 0);
                if (abs(o.w - b.w) < 0.5 && distance(o.xyz, b.xyz) < 3.0) { dup = true; break; }
            }
            if (!dup) {
                if (b.w < 5.5) sum += dynPointLight(feet, worldN, b.xyz, PREDATOR_LIGHT_RANGE, toLinear(PREDATOR_LIGHT_COLOR) * 0.5);
                else           sum += dynPointLight(feet, worldN, b.xyz, JELLYFISH_LIGHT_RANGE, toLinear(JELLYFISH_LIGHT_COLOR) * 0.6);
            }
        }
    }
    #ifdef FLASH_ON
    if (textureSize(flashSampler, 0) == ivec2(FLASH_SLOTS, 1))
    for (int i = 0; i < FLASH_SLOTS; i++) {
        vec4 f = texelFetch(flashSampler, ivec2(i, 0), 0);
        if (f.w < 0.5) continue;
        float age = frameTimeCounter - (f.w - 1.0);
        if (age < 0.0 || age > FLASH_TIME) continue;
        float k = exp(-age / (FLASH_TIME * 0.25)) * (1.0 - age / FLASH_TIME);
        sum += dynPointLight(feet, worldN, f.xyz - cameraPosition, FLASH_RANGE,
                             toLinear(lightSourceColor(ID_ANNIHILATION).rgb) * 4.0 * k) * PROJECTILE_LIGHT_STRENGTH;
    }
    #endif
    return sum * BLOCKLIGHT_STRENGTH;
}
#endif

// cor da luz de bloco num ponto (feet = posição relativa à câmera); a = quanto apaga as cores
vec4 blockLightTint(vec3 feet, vec3 worldN, out float arc) {
    vec4 tint = vec4(TORCH_R, TORCH_G, TORCH_B, 0.0);
    arc = 0.0;
    #ifdef COLORED_LIGHTS_ON
    vec3 rel = feet + fract(cameraPosition) + worldN * 0.6 + vec3(VOX_SIZE / 2);
    vec3 uv = rel / vec3(VOX_SIZE);
    if (all(greaterThan(uv, vec3(0.0))) && all(lessThan(uv, vec3(1.0))) && textureSize(floodSamplerA, 0) == VOX_SIZE) {
        vec4 f = (frameCounter % 2 == 0) ? texture(floodSamplerB, uv) : texture(floodSamplerA, uv);
        float m = max(f.r, max(f.g, f.b));
        // perto da borda do volume volta aos poucos para a cor padrão
        vec3 edge = min(uv, 1.0 - uv) * vec3(VOX_SIZE);
        float w = smoothstep(0.0, 0.004, m) * smoothstep(0.0, 6.0, min(edge.x, min(edge.y, edge.z)));
        if (m > 1e-6) {
            tint = mix(tint, vec4(f.rgb / m, clamp(f.a / m, 0.0, 1.0)), w);
            arc = clamp(-f.a / m, 0.0, 1.0) * w; // parte da luz que vem de arco elétrico
        }
    }
    #endif
    return tint;
}

// arco elétrico: oscila rápido e às vezes quase apaga, como uma solda
float arcFlicker() {
    float t = frameTimeCounter;
    float fast = 0.18 * sin(t * 47.0) * sin(t * 23.3 + 1.3) + 0.10 * sin(t * 91.0);
    float k = floor(t * 14.0);
    float dip = step(0.88, fract(sin(k * 91.37) * 43758.55)) * 0.55;
    return clamp(1.0 + fast - dip, 0.25, 1.4);
}

// cor da luz segurada na mão (item.properties 10200..)
vec4 handLightTint() {
    int id = heldBlockLightValue2 > heldBlockLightValue ? heldItemId2 : heldItemId;
    vec4 c = lightSourceColor(id >= ID_LIGHT_FIRST && id <= ID_LIGHT_LAST ? id : ID_EMISSIVE);
    c.a = max(c.a, 0.0);
    return c;
}

// Luz de tochas, lâmpadas, lava etc. (canal de luz de bloco do lightmap)
vec3 getBlockLight(float lmx) {
    float flicker = 1.0;
    #ifdef TORCH_FLICKER
    flicker = 1.0 + 0.04 * sin(frameTimeCounter * 7.3) * sin(frameTimeCounter * 3.1 + 1.7);
    #endif
    vec3 torch = vec3(TORCH_R, TORCH_G, TORCH_B);
    return torch * (pow(lmx, 4.0) * 2.5 + pow(lmx, 1.5) * 0.25) * BLOCKLIGHT_STRENGTH * flicker;
}


// Luz dinâmica de tocha/lanterna segurada na mão (como o lightmap: cai 1 nível por bloco)
float handLight(vec3 viewPos) {
    #ifdef HAND_LIGHT
    float level = float(max(heldBlockLightValue, heldBlockLightValue2));
    return clamp((level - length(viewPos)) / 15.0, 0.0, 1.0);
    #else
    return 0.0;
    #endif
}

// Multiplicador de luz final para um ponto
// separa a luz de bloco (blockOut, com cor) do resto; mono = quanto a luz de bloco apaga as cores
vec3 computeLightingSplit(vec3 viewPos, vec3 viewNormal, vec2 lm, int mat, out vec3 shadowOut, out vec3 blockOut, out float mono) {
    vec3 L = normalize(shadowLightPosition);
    float NdotL = (mat == MAT_FOLIAGE) ? 0.6 : max(dot(viewNormal, L), 0.0);
    vec3 feet = viewToFeet(viewPos);
    vec3 worldN = (mat == MAT_FOLIAGE) ? vec3(0.0) : mat3(gbufferModelViewInverse) * viewNormal;

    vec3 shadow = vec3(0.0);
    if (NdotL > 0.0) shadow = getShadow(feet, worldN, lm.y) * smoothstep(0.0, 0.25, lm.y);
    shadowOut = shadow;

    vec3 direct  = getLightColor() * NdotL * shadow;
    #if defined DIM_MERCURY && defined MERCURY_AURORA_SUN
    {
        // Mercúrio: o Sol de cada ponto depende de onde ele está em relação à linha da aurora.
        // O mapa de sombras do Iris é sempre o do sol fixo (~28° no leste); ele só vale onde o Sol
        // de verdade está perto dessa direção. Longe dela, a sombra vira a luz do céu do Minecraft.
        vec3 sW = mercurySunDir(feet.x + cameraPosition.x);
        vec3 Lm = mat3(gbufferModelView) * sW;
        float nl = (mat == MAT_FOLIAGE) ? 0.6 : max(dot(viewNormal, Lm), 0.0);
        float agree = smoothstep(0.88, 0.97, dot(sW, normalize(mat3(gbufferModelViewInverse) * L)));
        vec3 fb = vec3(smoothstep(0.75, 0.95, lm.y));
        vec3 sh = fb;
        if (agree > 0.0 && nl > 0.0) sh = mix(fb, getShadow(feet, worldN, lm.y) * smoothstep(0.0, 0.25, lm.y), agree);
        float e = sW.y;
        vec3 sunC = vec3(1.0, 0.99, 0.97) * SUN_BRIGHTNESS * MERCURY_SUN * smoothstep(-0.01, 0.02, e);
        shadowOut = sh;
        direct = sunC * nl * sh;
    }
    #endif
    #if defined DIM_ENCELADUS && defined ENCELADUS_TRUE_SUN
    {
        // Encélado: a luz vem do Sol que o mod desenha (tempo do dia + latitude). O mapa de sombras
        // do Iris é o do Sol parado do fixed_time; ele só vale quando o Sol de verdade está perto dessa
        // direção. Longe dela, a sombra vira a luz do céu do Minecraft (aberto = sol, coberto = sombra).
        vec3 sW = enceladusSunDir();
        vec3 Le = mat3(gbufferModelView) * sW;
        float nl = (mat == MAT_FOLIAGE) ? 0.6 : max(dot(viewNormal, Le), 0.0);
        float agree = smoothstep(0.88, 0.97, dot(sW, normalize(mat3(gbufferModelViewInverse) * L)));
        vec3 fb = vec3(smoothstep(0.75, 0.95, lm.y));
        vec3 sh = fb;
        if (agree > 0.0 && nl > 0.0) sh = mix(fb, getShadow(feet, worldN, lm.y) * smoothstep(0.0, 0.25, lm.y), agree);
        shadowOut = sh;
        direct = getLightColor() * nl * sh;
    }
    #endif
    // hemisfério: faces para cima recebem o céu todo; para baixo, só luz rebatida do chão
    float skyF = (mat == MAT_FOLIAGE) ? 0.75 : 0.5 + 0.5 * worldN.y;
    vec3 bounce = getLightColor() * vec3(0.9, 0.85, 0.75) * GROUND_BOUNCE;
    #ifdef DIM_VENUS
    // Vênus: o topo das nuvens (muito claro) devolve o sol para cima: brilho amarelado por baixo
    bounce = getLightColor() * toLinear(VENUS_FOG) * 0.35 * VENUS_CLOUD_GLOW + getAmbientColor() * 0.3;
    #endif
    #ifdef DIM_ORBIT
    // nada de chão embaixo: o que vem de baixo é a luz da Terra (abaixo). Precisa vir antes do
    // ambiente; antes estava depois e não fazia nada (o Sol "rebatido" clareava as faces de baixo).
    bounce = vec3(0.0);
    #endif
    vec3 ambient = (getAmbientColor() * mix(0.45, 1.0, skyF) + bounce * (1.0 - skyF))
                 * (lm.y * lm.y * 0.85 + lm.y * 0.15) + vec3(MIN_LIGHT);
    #if defined DIM_MOON && !defined DIM_MERCURY && !defined DIM_POCKET
    // luz do planeta parado no céu (só se nota na sombra): azulada da Terra na Lua, alaranjada de
    // Júpiter nas luas dele (forte em Io, quase nada em Calisto), amarelada de Saturno em Encélado
    {
        vec3 nW = (mat == MAT_FOLIAGE) ? vec3(0.0, 1.0, 0.0) : worldN;
        #ifdef DIM_ORBIT
        // P32: luz difusa da Terra azul uniforme (albedo de Bond 0,30) = Sol x albedo x 0,88 x cos(zeta) x G(beta).
        // zeta = ângulo do Sol no chão logo abaixo da estação (cos zeta = -S.E); G = fator de forma da
        // calota de 20° que a estação vê. Some antes do Sol (o chão escurece antes). Só chega onde há
        // caminho livre até a Terra (orbitEarthVisible): dentro da estação, só pelas janelas viradas para ela.
        float cosZ = max(-dot(orbitSunDir(), orbitEarthDir()), 0.0);
        float g = (mat == MAT_FOLIAGE) ? 0.5 : orbitEarthView(nW);
        float eVis = cosZ * g > 0.0 ? orbitEarthVisible(feet, (mat == MAT_FOLIAGE) ? vec3(0.0) : worldN, lm.y) : 0.0;
        ambient += vec3(1.0, 0.98, 0.96) * MOON_SUN_BOOST * SUN_BRIGHTNESS * ORBIT_EARTH_ALBEDO * 0.88
                 * cosZ * g * ORBIT_EARTHSHINE * eVis;
        #else
        float e = max(dot(nW, planetShineDir()), 0.0) * 0.8 + 0.2;
        ambient += PLANET_SHINE_COLOR * PLANET_SHINE_K * e * (lm.y * lm.y);
        #endif
    }
    #endif
    float hand = handLight(viewPos);
    float arc;
    vec4 tint = blockLightTint(feet, worldN, arc);
    if (hand > lm.x) tint = mix(tint, handLightTint(), smoothstep(0.0, 0.15, hand - lm.x));
    // getBlockLight usa a cor das tochas; troca pela cor do lugar
    vec3 torch = vec3(TORCH_R, TORCH_G, TORCH_B);
    blockOut = getBlockLight(max(lm.x, hand)) / torch * tint.rgb;
    mono = max(tint.a, 0.0) * LPS_DESATURATION;
    #ifdef ARC_FLICKER
    blockOut *= mix(1.0, arcFlicker(), arc);
    #endif
    #ifdef DYN_LIGHTS_ON
    blockOut += dynamicLights(feet, worldN);
    #endif
    return direct + ambient;
}

vec3 computeLighting(vec3 viewPos, vec3 viewNormal, vec2 lm, int mat, out vec3 shadowOut) {
    vec3 b; float m;
    return computeLightingSplit(viewPos, viewNormal, lm, mat, shadowOut, b, m) + b;
}

// cor final de uma superfície: sob sódio de baixa pressão a luz de bloco só mostra o brilho, não a cor
vec3 shadeSurface(vec3 albedo, vec3 viewPos, vec3 viewNormal, vec2 lm, int mat) {
    vec3 s, b; float m;
    vec3 L = computeLightingSplit(viewPos, viewNormal, lm, mat, s, b, m);
    vec3 grey = vec3(dot(albedo, vec3(0.2126, 0.7152, 0.0722)));
    return albedo * L + mix(albedo, grey, m) * b;
}

// ---------- Gemas (P20 do mod): reflexo e cintilação, sem luz própria ----------
// Só reflete a luz que já chega ao ponto: sol/lua com sombra (s), luz de bloco com cor (b) e o céu
// (pela luz do céu do lugar). No escuro total a gema fica escura. As facetas são uma por texel
// (1/16 de bloco), presas ao mundo, cada uma com a normal um pouco torta: ao andar em volta, outras
// facetas acendem. A luz de bloco não tem direção no lightmap, então a faceta brilha quando aponta
// para o olho (a tocha costuma estar perto de quem olha).
float gemHash(vec3 p) { return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453); }
vec3 gemSpecular(vec3 albedo, vec3 viewPos, vec3 viewNormal, vec2 lm, int mat, vec3 s, vec3 b) {
    vec3 V = -normalize(viewPos);
    vec3 n = normalize(viewNormal);
    vec3 nW = mat3(gbufferModelViewInverse) * n;
    vec3 wp = viewToFeet(viewPos) + cameraPosition;
    float mx = max(albedo.r, max(albedo.g, albedo.b));
    float mn = min(albedo.r, min(albedo.g, albedo.b));
    vec3 tint = mix(vec3(1.0), albedo / max(mx, 1e-3), 0.6); // reflexo na cor da gema
    bool polished = (mat == MAT_POLISHED || mat == MAT_OPAL);
    float k = 1.0;
    if (mat == MAT_GEM_ORE)  k = 0.6 * GEM_ORE_SHINE * smoothstep(0.18, 0.45, (mx - mn) / max(mx, 1e-3)); // rocha cinza não brilha
    if (mat == MAT_GEM_ITEM) k = 0.6;
    if (polished)            k = 0.5;
    vec3 cell = floor(wp * 16.0 + nW * 0.02);
    vec3 hv = vec3(gemHash(cell), gemHash(cell + 17.3), gemHash(cell + 41.1)) - 0.5;
    vec3 fn = normalize(mat3(gbufferModelView) * normalize(nW + hv * (polished ? 0.12 : 0.7)));
    vec3 H = normalize(normalize(shadowLightPosition) + V);
    vec3 spec = getLightColor() * s * pow(max(dot(fn, H), 0.0), polished ? 120.0 : 400.0) * (polished ? 1.5 : 6.0);
    spec += b * pow(max(dot(fn, V), 0.0), polished ? 24.0 : 60.0) * (polished ? 0.6 : 2.5);
    float F = 0.04 + 0.96 * pow(1.0 - max(dot(n, V), 0.0), 5.0);
    spec += getBiomeSky(reflect(-V, n)) * F * lm.y * lm.y * 0.5;
    if (mat == MAT_OPAL) {
        // opalescência: o jogo de cores muda com o ângulo e com o lugar, sempre com a luz que chega
        vec3 play = 0.5 + 0.5 * cos(6.2832 * (dot(V, fn) * 1.5 + gemHash(floor(wp * 4.0)) + vec3(0.0, 0.33, 0.67)));
        tint = mix(tint, play, 0.7);
        spec += albedo * (getAmbientColor() * lm.y * lm.y + b + getLightColor() * s * max(dot(n, normalize(shadowLightPosition)), 0.0)) * play * 0.15;
    }
    return spec * tint * k * GEM_SPARKLE;
}

vec3 shadeGem(vec3 albedo, vec3 viewPos, vec3 viewNormal, vec2 lm, int mat) {
    vec3 s, b; float m;
    vec3 L = computeLightingSplit(viewPos, viewNormal, lm, MAT_DEFAULT, s, b, m);
    vec3 grey = vec3(dot(albedo, vec3(0.2126, 0.7152, 0.0722)));
    return albedo * L + mix(albedo, grey, m) * b + gemSpecular(albedo, viewPos, viewNormal, lm, mat, s, b);
}

vec3 computeLighting(vec3 viewPos, vec3 viewNormal, vec2 lm, int mat) {
    vec3 s;
    return computeLighting(viewPos, viewNormal, lm, mat, s);
}

#endif
