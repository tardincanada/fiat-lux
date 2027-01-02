#ifndef COMMON_GLSL
#define COMMON_GLSL
#include "/lib/settings.glsl"

uniform mat4 gbufferModelView;
uniform mat4 gbufferModelViewInverse;
uniform mat4 gbufferProjection;
uniform mat4 gbufferProjectionInverse;
uniform mat4 shadowModelView;
uniform mat4 shadowProjection;
uniform vec3 shadowLightPosition;
uniform vec3 sunPosition;
uniform vec3 upPosition;
uniform vec3 cameraPosition;
uniform vec3 skyColor;
uniform vec3 fogColor;
uniform float frameTimeCounter;
#if defined DIM_MOON || defined DIM_MARS || defined DIM_VENUS
// a Lua, Marte e Vênus não têm chuva: o Minecraft copia a chuva do mundo normal, então o shader ignora
const float rainStrength = 0.0;
const float thunderStrength = 0.0;
#else
uniform float rainStrength;
uniform float thunderStrength;
#endif
uniform float viewWidth;
uniform float viewHeight;
uniform float far;
uniform int frameCounter;
uniform int isEyeInWater;
uniform ivec2 eyeBrightnessSmooth;
// uniforms de bioma (shaders.properties)
uniform float skyVivid;      // céu: Vivo
uniform float superMoon;     // Super Lua do Elementar (P39): 0 a 1 na noite dela
#define SUPER_MOON_TINT vec3(1.0, 0.32, 0.26) // a cor que o mod dá à lua
uniform float skyHazy;       // céu: Nebuloso
uniform float biomeOvercast; // céu: Nublado (permanente)
uniform float cloudCirrus;   // nuvens: Cirros
uniform float cloudStratus;  // nuvens: Estratos
uniform float cloudFew;      // nuvens: Poucas
uniform float cloudNone;     // nuvens: Nenhuma
uniform float fogLight;      // neblina: Leve
uniform float fogDense;
uniform float fogHumid;      // neblina: Úmida (selva), mais leve que a Densa      // neblina: Densa
// cor da água por bioma (0..1, com transição de 20 s)
uniform float waterSea;      // bioma de mar/praia (decide a água ao redor da câmera submersa)
uniform float waterWarm;     // oceano morno -> S1
uniform float waterCold;     // oceano frio/profundo -> S3
uniform float waterGlacial;  // montanha/neve/taiga -> D1
uniform float waterSwamp;    // pântano -> D3
uniform float snowFall;      // 1 onde a precipitação é neve
uniform float waterMud;      // selva/savana/badlands -> D4

// ---------- Órbita da Terra (DIM_ORBIT, P32 do mod; DIM_MOON também vem definido) ----------
// A estação não gira: a Terra dá uma volta em torno dela a cada órbita (110400 ticks) e o Sol fica
// parado (P33; antes dava 1 volta em 365 dias do jogo). Fórmulas iguais às do mod (orbit/OrbitMath.java), com
// t = worldDay * 24000 + worldTime. Desde a 3.103.2 a dimensão tem fixed_time 813, e com o sunPathRotation 51.92
// (settings.glsl) o Sol do Iris cai exatamente em S; a matriz montada aqui continua igual à do Iris.
#ifdef DIM_ORBIT
uniform int worldTime;
uniform int worldDay;
uniform mat4 shadowModelViewInverse;
#define ORBIT_EARTH_RADIUS_COS 0.34202 // cos 70°: a Terra ocupa 70° de raio no céu
vec3 orbitEarthDir() {
    // 23 dias de 24000 = 5 órbitas exatas: o resto por 23 mantém a conta inteira e precisa
    int tE = ((worldDay % 23) * 24000 + worldTime) % 110400;
    float th = 6.2831853 * float(tE) / 110400.0;
    return vec3(sin(th), 0.0, -cos(th));
}
vec3 orbitSunDir() {
    // P33 (Elementar 3.103.2): o Sol ficou parado (não dá mais a volta de 365 dias), a 70° de rumo e 15° de altura,
    // para coincidir sempre com o Sol do Iris (fixed_time 813 + sunPathRotation 51.92)
    const float b = 1.2217305; // 70°
    const float c15 = 0.96593, s15 = 0.25882;
    return vec3(c15 * sin(b), s15, -c15 * cos(b));
}
// 1 ao Sol, 0 na sombra da Terra; crepúsculo de 1° (uns 8 s), como o mod
float orbitDay() {
    float ang = degrees(acos(clamp(dot(orbitSunDir(), orbitEarthDir()), -1.0, 1.0)));
    return clamp((ang - 70.0 + 0.5) / 1.0, 0.0, 1.0);
}
// fator de forma de uma placa de normal n vendo a calota da Terra a 400 km (horizonte a 70°)
float orbitEarthView(vec3 n) {
    float cb = clamp(dot(n, orbitEarthDir()), -1.0, 1.0);
    const float H = 1.0641778;          // 1 / sin 70°
    const float x = 0.36397023;         // sqrt(H^2 - 1)
    if (cb >= 0.93969) return cb;       // beta <= 20°
    if (cb <= -0.93969) return 0.0;     // beta >= 160°
    float sb = sqrt(max(1.0 - cb * cb, 1e-6));
    float y = clamp(-x * cb / sb, -1.0, 1.0);
    float sy = sqrt(max(1.0 - y * y, 0.0));
    float F = (cb * acos(y) - x * sb * sy) / (3.14159265 * H * H) + atan(sb * sy / x) / 3.14159265;
    return max(F * H * H, 0.0);
}
// matriz de sombra montada pela direção S. Guarda o deslocamento de "encaixe" que o Iris põe na dele
// (para a sombra não tremer ao andar) e a distância de 100 blocos até o plano da sombra.
mat4 orbitShadowMV() {
    vec3 S = orbitSunDir();
    vec3 X = normalize(cross(vec3(0.0, 1.0, 0.0), S));
    vec3 Y = cross(S, X);
    mat3 Ro = transpose(mat3(X, Y, S));
    mat3 Ri = mat3(shadowModelView);
    vec3 snap = transpose(Ri) * (shadowModelView[3].xyz - vec3(0.0, 0.0, -100.0));
    mat4 m = mat4(Ro);
    m[3] = vec4(Ro * snap + vec3(0.0, 0.0, -100.0), 1.0);
    return m;
}
mat4 orbitShadowMVInv() {
    mat4 m = orbitShadowMV();
    mat3 Rt = transpose(mat3(m));
    mat4 inv = mat4(Rt);
    inv[3] = vec4(-(Rt * m[3].xyz), 1.0);
    return inv;
}
// passa um vértice do espaço de sombra do Iris para o da órbita (shadow.vsh)
vec4 orbitFromIrisShadow(vec4 v) { return orbitShadowMV() * (shadowModelViewInverse * v); }
// daqui em diante todo o pack usa o Sol de verdade
#define shadowModelView orbitShadowMV()
#define shadowModelViewInverse orbitShadowMVInv()
#define shadowLightPosition (mat3(gbufferModelView) * orbitSunDir() * 100.0)
#define sunPosition (mat3(gbufferModelView) * orbitSunDir() * 100.0)
#endif

// IDs vindos de block.properties
#define ID_EMISSIVE    10000
#define ID_FOLIAGE     10001
#define ID_WATER       10002
#define ID_SALT_WATER  10003
#define ID_BRINE       10004
#define ID_LEAVES      10005   // folhas: balançam inteiras
#define ID_PLANT       10006   // plantas baixas: só a ponta balança
#define ID_TALL_LOW    10007   // planta de dois blocos, metade de baixo
#define ID_TALL_HIGH   10008   // planta de dois blocos, metade de cima
#define ID_ICE         10009   // gelo translúcido (gbuffers_water)
#define ID_TITAN_METHANE 10011 // mares de metano de Titã (líquido parecido com água, cor de chá)
#define ID_TITAN_ETHANE  10012 // mares de etano de Titã (cor de mel)
#define ID_GLOW_PLANT  10013   // fungo em cruz com pontinhos de brilho fraco (armilária, flor-de-coco)
#define ID_GLOW_SOLID  10014   // fungo sólido com brilho fraco (panelo)
#define ID_GEM_CLUSTER 10015   // drusas de gema (cruz)
#define ID_GEM_POLISHED 10016  // blocos de gema opacos e polidos
#define ID_GEM_OPAL    10017   // opala e pedra-da-lua (jogo de cores)
#define ID_GEM_ORE     10018   // minérios de gema
#define ID_GEM_GLASS   10019   // blocos de gema translúcidos (gbuffers_water)
#define ID_GEM_ITEM    10020   // gemas brutas e lapidadas (item.properties)
#define ID_SEPARATOR_PLASMA 10223 // Separador Elementar aceso: só a janela brilha (P23)
#define ID_ASSEMBLY_FIELD   10224 // Assimilador de Matéria aceso: só a janela (P24)
#define ID_TELEPORT_FIELD   10225 // Placa de Teleporte pronta: anéis e centro do topo (P25)
#define ID_EMERALD_ANCHOR   10226 // Âncoras de Esmeralda ligadas: runas e veios verdes (P26)
#define ID_LAMP_FIRST 10227 // P27, P29 a P32: estufa, lâmpadas elétricas, pontos quânticos, nanorreparo, tela
#define ID_LAMP_LAST  10253
// cor sRGB da face acesa das Lâmpadas de Pontos Quânticos (P30), na ordem dos IDs 10236..10251
vec3 quantumDotSrgb(int i) {
    const vec3 c[16] = vec3[16](vec3(250, 250, 255), vec3(255, 140, 30), vec3(235, 60, 220), vec3(110, 190, 255),
        vec3(255, 235, 40), vec3(140, 255, 40), vec3(255, 140, 190), vec3(170, 170, 180), vec3(215, 215, 222),
        vec3(30, 230, 230), vec3(150, 60, 255), vec3(50, 80, 255), vec3(200, 120, 60), vec3(40, 220, 60),
        vec3(255, 30, 30), vec3(110, 50, 255));
    return c[clamp(i, 0, 15)] / 255.0;
}
// P34: Mesas de Estudo elétricas acesas (powered=true): só a tela brilha
#define ID_STUDY_CRT   10254 // Terminal de Fósforo Verde: letras verdes da tela crt_on
#define ID_STUDY_LCD   10255 // Computador Tudo-em-um: tela clara aio_on
#define ID_STUDY_HOLO  10256 // (fim do bloco P34)
// P36 a P38 (Elementar 3.112 a 3.121)
#define ID_POCKET_WALL  10257 // Parede Dimensional acesa: painel de luz por igual, fraco
#define ID_GAS_MANTLE   10258 // Lampião a Gás das cidades fabris (bloco na camada translúcida)
#define ID_DUNGEON_TORCH 10259 // Tocha do Calabouço acesa: mais alaranjada que a tocha comum
#define ID_POCKET_BASE  10260 // Base de Bolso pronta: anel violeta do topo
// P40 e P41 (Elementar 3.125 e 3.126)
#define ID_DIGITAL_CLOCK 10261 // Relógio de LED: a caixa preta não brilha; os dígitos verdes vêm do renderizador
#define ID_WOOD_STOVE    10262 // Fogão de barro e de ferro acesos: fogo na boca e nas bocas de cima
#define ID_GAS_STOVE     10263 // Fogão a gás aceso: chamas azuis // Display Holográfico: painel, cone e frisos ciano (bloco na camada translúcida)
// quanto cada pixel da textura (sRGB da textura, sem a cor do vértice) faz parte da tela acesa.
// As regras vêm das cores das texturas do mod 3.107.0: o plástico bege, o alumínio, o teclado
// e o grafite ficam de fora.
float studyScreenMask(int id, vec3 t) {
    if (id == ID_STUDY_CRT) {
        // letras verdes (90,255,130); o fundo quase preto (10,22,12) brilha só um pouco
        float text = smoothstep(0.30, 0.45, t.g - max(t.r, t.b)) * step(0.8, t.g);
        float bg = step(t.r + 0.03, t.g) * step(t.b + 0.03, t.g) * step(max(t.r, max(t.g, t.b)), 0.12);
        return max(text, bg * 0.25);
    }
    if (id == ID_STUDY_LCD) {
        // as cores exatas da janela da aio_on (o teclado branco tem 225,227,232, perto de 225,228,234)
        const vec3 pal[10] = vec3[10](vec3(246, 244, 240), vec3(225, 228, 234), vec3(60, 120, 230), vec3(210, 212, 218),
            vec3(120, 90, 70), vec3(255, 255, 255), vec3(90, 90, 100), vec3(90, 110, 140), vec3(90, 150, 140), vec3(140, 140, 150));
        float m = 0.0;
        for (int i = 0; i < 10; i++) {
            vec3 d = abs(t - pal[i] / 255.0);
            m = max(m, 1.0 - smoothstep(0.0025, 0.0035, max(d.r, max(d.g, d.b))));
        }
        return m;
    }
    if (id == ID_GAS_MANTLE) {
        // vidro amarelado (255,236,170) e a camisa clara no meio (255,250,220); a armação preta fica de fora
        float glass = step(0.95, t.r) * step(0.85, t.g) * step(t.b, 0.75);
        float mantle = step(0.95, t.r) * step(0.95, t.g) * step(0.80, t.b);
        return glass * 0.55 + mantle * 1.6;
    }
    // holograma: ciano do painel, do cone e dos frisos (azul bem acima do vermelho); grafite não
    return smoothstep(0.25, 0.35, t.b - t.r) * smoothstep(0.50, 0.60, t.b) * smoothstep(0.45, 0.52, t.g);
}
// tremor da tela: barra que rola devagar no CRT, ondulação suave no holograma, a tela LCD fica firme
float studyScreenPulse(int id, vec3 worldPos, float tm) {
    if (id == ID_STUDY_CRT)
        return 0.92 + 0.08 * smoothstep(0.7, 1.0, fract(worldPos.y * 2.0 - tm * 0.35)) + 0.02 * sin(tm * 47.0) * sin(tm * 13.0);
    if (id == ID_GAS_MANTLE) return 1.0 + 0.015 * sin(tm * 9.0 + worldPos.x * 1.7) * sin(tm * 4.1 + worldPos.z); // camisa: quase firme
    if (id == ID_STUDY_HOLO)
        return 0.82 + 0.10 * sin(tm * 2.3 + worldPos.y * 7.0) + 0.05 * sin(tm * 6.1 + dot(worldPos, vec3(3.1, 0.0, 2.3)));
    return 1.0;
}
// brilho de cada tela: o holograma é ficção (como o Assimilador), as outras são telas de verdade
#define studyScreenGlow(id) ((id) == ID_STUDY_HOLO ? FICTION_GLOW : LAMP_GLOW)
// blocos translúcidos (gbuffers_water) que brilham pela regra de cima: holograma e Lampião a Gás
bool isForwardGlowId(int id) { return (id >= ID_STUDY_CRT && id <= ID_STUDY_HOLO) || id == ID_GAS_MANTLE; }
#define ID_SILICATE_LAVA 10222 // lava de Io (silicato a ~1600 °C): mais amarela e clara que a vanilla
bool isFoliageId(int id) { return id == ID_FOLIAGE || (id >= ID_LEAVES && id <= ID_TALL_HIGH) || id == ID_GLOW_PLANT; }
// líquidos com ondas, reflexo e absorção (água, água salgada, salmoura, metano e etano de Titã)
bool isWaterId(int id) { return (id >= ID_WATER && id <= ID_BRINE) || id == ID_TITAN_METHANE || id == ID_TITAN_ETHANE; }
// 10100..10199: radioativo; dezena = brilho no ar (0-9), unidade = brilho na água (0-9)
#define ID_RADIOACTIVE 10100
// 10200..10299: fontes de luz com cor própria (ver lightSourceColor)
#define ID_LIGHT_FIRST 10200
#define ID_LIGHT_LAST  10299

// Materiais gravados no G-buffer (colortex2.b)
#define MAT_DEFAULT     0
#define MAT_EMISSIVE    1
#define MAT_RADIOACTIVE 2
#define MAT_FOLIAGE     3
#define MAT_WATER       4
#define MAT_GEM         5   // cristal: facetas que cintilam
#define MAT_POLISHED    6   // pedra de gema polida
#define MAT_OPAL        7   // polida com jogo de cores
#define MAT_GEM_ORE     8   // minério: só os pixels da gema
#define MAT_GEM_ITEM    9   // gema na mão / no chão
bool isGemMat(int m) { return m >= MAT_GEM && m <= MAT_GEM_ITEM; }

vec3 toLinear(vec3 c) { return pow(max(c, 0.0), vec3(2.2)); }

// Quanto de uma textura "brilha": partes claras e saturadas (fogo, lava, filamento)
// ou quase brancas. Metal cinza claro de máquina não brilha.
float emissiveMask(vec3 c) {
    float mx = max(c.r, max(c.g, c.b));
    float mn = min(c.r, min(c.g, c.b));
    float sat = (mx - mn) / max(mx, 1e-4);
    float lum = dot(c, vec3(0.299, 0.587, 0.114));
    return max(smoothstep(0.55, 0.95, mx) * smoothstep(0.25, 0.55, sat), smoothstep(0.82, 0.97, lum));
}

int idToMaterial(int id) {
    if (id == ID_EMISSIVE)    return MAT_EMISSIVE;
    if (id >= ID_LIGHT_FIRST && id <= ID_LIGHT_LAST) return MAT_EMISSIVE;
    if (id >= 10100 && id < 10200) return MAT_RADIOACTIVE;
    if (isFoliageId(id))      return MAT_FOLIAGE;
    if (isWaterId(id))        return MAT_WATER;
    if (id == ID_GEM_CLUSTER || id == ID_GEM_GLASS) return MAT_GEM;
    if (id == ID_GEM_POLISHED) return MAT_POLISHED;
    if (id == ID_GEM_OPAL)    return MAT_OPAL;
    if (id == ID_GEM_ORE)     return MAT_GEM_ORE;
    if (id == ID_GEM_ITEM)    return MAT_GEM_ITEM;
    return MAT_DEFAULT;
}

// classe do líquido: 0 doce, 1 salgada, 2 salmoura, 3 metano de Titã, 4 etano de Titã.
// Vai junto com a luz do céu em colortex4.b; a máscara (.a) fica sempre 1.0,
// porque o gbuffers_water mistura (blend) pelo alfa e um alfa < 1 corrompia os dados.
float waterClassFromId(int id) {
    if (id == ID_SALT_WATER) return 1.0;
    if (id == ID_BRINE)      return 2.0;
    if (id == ID_TITAN_METHANE) return 3.0;
    if (id == ID_TITAN_ETHANE)  return 4.0;
    return 0.0;
}
float packWaterB(float cls, float skyl) { return (cls + clamp(skyl, 0.0, 1.0) * 0.95) / 5.0; }
void unpackWaterB(float b, out float cls, out float skyl) {
    float v = b * 5.0;
    cls = floor(v + 0.001);
    skyl = clamp((v - cls) / 0.95, 0.0, 1.0);
}

// brilho de Cherenkov (x = no ar, y = na água), 0..1
vec2 cherenkovLevels(int id) {
    if (id < 10100 || id >= 10200) return vec2(0.0);
    int k = id - 10100;
    return vec2(float(k / 10), float(k - (k / 10) * 10)) / 9.0;
}

vec3 screenToView(vec2 uv, float depth) {
    vec4 p = gbufferProjectionInverse * vec4(vec3(uv, depth) * 2.0 - 1.0, 1.0);
    return p.xyz / p.w;
}

vec3 viewToScreen(vec3 viewPos) {
    vec4 p = gbufferProjection * vec4(viewPos, 1.0);
    return p.xyz / p.w * 0.5 + 0.5;
}

vec3 viewToFeet(vec3 viewPos) {
    return (gbufferModelViewInverse * vec4(viewPos, 1.0)).xyz;
}

// Normal em 2 canais (projeção azimutal de Lambert)
vec2 encodeNormal(vec3 n) {
    float p = sqrt(max(n.z * 8.0 + 8.0, 1e-5));
    return n.xy / p + 0.5;
}
vec3 decodeNormal(vec2 enc) {
    vec2 f = enc * 4.0 - 2.0;
    float d = dot(f, f);
    float g = sqrt(max(1.0 - d / 4.0, 0.0));
    return vec3(f * g, 1.0 - d / 2.0);
}

// 0 no chão, 1 em ALT_FULL: céu mais escuro, menos neblina, sol mais forte
float altitudeFactor() { return smoothstep(ALT_START, ALT_FULL, cameraPosition.y); }
// Alturas das camadas de nuvens (baixa, média, alta). Na chuva elas se afastam:
// a de baixo desce, a do meio fica, a de cima sobe até a altura dos cirros.
vec3 cloudLayerHeights() {
    float r = rainStrength;
    // úmido (selva, pântano, cogumelos): base 16 mais baixa; seco (deserto, savana, badlands, picos): 24 mais alta
    float low = CLOUD_HEIGHT - CLOUD_RAIN_DROP * r + CLOUD_BIOME_SHIFT * (24.0 * fogLight - 16.0 * fogDense);
    #if CLOUD_LAYERS == 3
    // na chuva as camadas se afastam PARA BAIXO: o topo fica fixo (272), porque o mundo
    // só vai até Y 319 e os picos acima do topo devem ficar secos mesmo com chuva cheia
    float mid = CLOUD_HEIGHT + CLOUD_LAYER_GAP - 0.5 * CLOUD_RAIN_DROP * r;
    float top = CLOUD_HEIGHT + 2.0 * CLOUD_LAYER_GAP;
    #else
    float mid = low, top = low;
    #endif
    return vec3(low, mid, top);
}
// topo da última camada: acima dele não chove nem fica nublado
float cloudTop() { return cloudLayerHeights().z; }

// 1 quando a câmera está acima da camada de nuvens mais alta
float aboveClouds() {
    #if defined CLEAR_ABOVE_CLOUDS && !defined DIM_MOON && !defined DIM_MARS && !defined DIM_VENUS && !defined DIM_TITAN
    float top = cloudTop();
    return smoothstep(top, top + 24.0, cameraPosition.y);
    #else
    return 0.0;
    #endif
}

// ---------- Lua (DIM_MOON) ----------
// direção da Terra no céu da Lua (espaço do mundo): para o norte (-Z) e ~55° para cima (P7 do mod)
#define MOON_EARTH_DIR vec3(0.0, 0.82, -0.57)

// ---------- Luas de Júpiter (DIM_JUPITER_MOON) e Encélado (DIM_ENCELADUS) ----------
// Sem ar, como a Lua (DIM_MOON também vem definido). O planeta fica parado no céu e devolve um pouco
// de luz do Sol: alaranjada (Júpiter) ou amarelada (Saturno). Força pelo tamanho no céu e pela
// distância ao Sol; PLANET_SIZE_K vem de tools/gen_dims.py (Io 1, Europa 0,4, Ganimedes 0,18, Calisto 0,045).
#ifdef DIM_JUPITER_MOON
// Júpiter: ao norte (-Z), 50° acima do horizonte (client/JovianSky.java do mod)
vec3 planetShineDir() { return vec3(0.0, 0.766, -0.643); }
#define PLANET_SHINE_COLOR vec3(1.0, 0.72, 0.45)
#define PLANET_SHINE_K (0.03 * PLANET_SIZE_K * JUPITER_SHINE)
#elif defined DIM_ENCELADUS
// Saturno (Elementar 3.73.1): a altura no céu depende da latitude, que vem de Z: chegada (Z 0) a 40° sul,
// polo sul em Z 590, equador ~470 blocos ao norte da chegada. Altura = 90° - |latitude|, do lado do equador.
vec3 planetShineDir() {
    float lat = clamp(-40.0 - cameraPosition.z * (50.0 / 590.0), -90.0, 90.0); // = enceladusLat()
    float e = radians(90.0 - abs(lat));
    return vec3(0.0, sin(e), lat < 0.0 ? -cos(e) : cos(e));
}
#define PLANET_SHINE_COLOR vec3(1.0, 0.90, 0.65)
#define PLANET_SHINE_K (0.02 * SATURN_SHINE)
#else
// a Terra vista da Lua
vec3 planetShineDir() { return normalize(MOON_EARTH_DIR); }
#define PLANET_SHINE_COLOR vec3(0.30, 0.45, 1.0)
#define PLANET_SHINE_K (0.012 * MOON_EARTHSHINE)
#endif

// ---------- Titã (DIM_TITAN) ----------
// cores do céu do mod (client/SaturnianSky.java), sRGB 0..1: névoa laranja de tolinas
#define TITAN_HORIZON vec3(0.66, 0.46, 0.23)
#define TITAN_ZENITH  vec3(0.43, 0.27, 0.12)

// Sol de Encélado (Elementar 3.74.2, Saturnian.enceladusClock): anda pelo tempo do dia, não pelo
// fixed_time da dimensão. Dia de 32880 ticks; h = 0 é o meio-dia local (Sol atrás de Saturno).
// Direção no mundo (x leste, y cima, z sul): (-sin h, cos φ cos h, sin φ cos h), φ = latitude.
#ifdef DIM_ENCELADUS
uniform int worldTime;
uniform int worldDay;
float enceladusLat() { return clamp(-40.0 - cameraPosition.z * (50.0 / 590.0), -90.0, 90.0); }
vec3 enceladusSunDir() {
    float t = float(worldDay - (worldDay / 137) * 137) * 24000.0 + float(worldTime);
    float h = 6.2831853 * mod(t, 32880.0) / 32880.0;
    float phi = radians(enceladusLat());
    return vec3(-sin(h), cos(phi) * cos(h), sin(phi) * cos(h));
}
#endif

// ---------- Mercúrio (DIM_MERCURY) ----------
// O dia em Mercúrio dura 176 dias da Terra: a linha da aurora anda pelo chão, em x = -tempo / 1200
// (1 bloco para o oeste por minuto). O Sol sobe 0,6° por bloco para o leste da linha, a pino a
// 150 blocos, e fica abaixo do horizonte a oeste dela (client/InnerSky.java do mod).
#ifdef DIM_MERCURY
uniform int worldTime;
uniform int worldDay;
float mercuryLineX() { return -(float(worldDay) * 20.0 + float(worldTime) / 1200.0); }
// altura do Sol em graus num ponto x do mundo
float mercurySunElev(float x) { return clamp((x - mercuryLineX()) * 0.6, -90.0, 90.0); }
// direção do Sol (espaço do mundo): nasce no leste (+X) e passa pelo zênite
vec3 mercurySunDir(float x) { float e = radians(mercurySunElev(x)); return vec3(cos(e), sin(e), 0.0); }
#endif

// ---------- Vênus (DIM_VENUS) ----------
#define VENUS_SKY vec3(0.910, 0.851, 0.627)  // #E8D9A0, céu do bioma
#define VENUS_FOG vec3(0.929, 0.863, 0.651)  // #EDDCA6, névoa
#define ID_VENUS_CLOUD 10010                 // periodic_elements:venus_cloud

// ---------- Marte (DIM_MARS) ----------
// cores do céu do mod (client/MarsSky.java), sRGB 0..1
#define MARS_HORIZON vec3(0.86, 0.72, 0.56)
#define MARS_ZENITH  vec3(0.64, 0.47, 0.34)
#define MARS_BLUE    vec3(0.42, 0.60, 0.86)  // brilho azul em volta do sol, forte no pôr do sol
#define MARS_DUST    vec3(0.58, 0.40, 0.27)  // tempestade de poeira
// Força da tempestade de poeira (0..1), lida da cor da névoa que o mod manda: ela vai do caramelo
// do horizonte (azul/vermelho = 0,65) ao marrom da poeira (0,47). A razão não muda quando a névoa
// escurece à noite; bem no escuro ela fica incerta, então pesa menos.
float marsStorm() {
    #ifndef MARS_STORMS
    return 0.0;
    #else
    vec3 f = fogColor;
    float ratio = f.b / max(f.r, 1e-3);
    float s = clamp((0.651 - ratio) / (0.651 - 0.466), 0.0, 1.0);
    return smoothstep(0.1, 0.9, s) * smoothstep(0.01, 0.06, f.r);
    #endif
}

float sunHeight() { return dot(normalize(sunPosition), normalize(upPosition)); }

// Cor do céu na direção (espaço de visão), já em linear
// (crepúsculo e noite). Não usa o fogColor do Minecraft: no pôr do sol ele muda conforme
// o jogador olha para o sol ou não, e o céu inteiro trocava de cor ao virar a câmera.
// skyColor depende só da hora, então o céu fica preso ao mundo.
vec3 getSkyColor(vec3 viewDir) {
    float upDot = dot(normalize(viewDir), normalize(upPosition));
    float t = 1.0 - exp(-max(upDot, 0.0) * 4.0);
    vec3 zen = toLinear(skyColor);
    vec3 hor = zen * 1.35 + vec3(0.004, 0.005, 0.008); // horizonte um pouco mais claro
    return mix(hor, zen, t);
}

// ---------------- Cor de cada fonte de luz ----------------
// rgb = cor da luz (máximo 1), a = quanto ela é monocromática (1 = sódio de baixa pressão: apaga as cores)
// a = -1 marca o arco elétrico (tremeluz)
vec4 lightSourceColor(int id) {
    if (id == 10200) return vec4(1.00, 0.60, 0.02, 1.0); // sódio de baixa pressão, 589 nm
    if (id == 10201) return vec4(0.86, 0.93, 1.00, 0.0); // LED branco frio (~6000 K)
    if (id == 10202) return vec4(1.00, 0.72, 0.42, 0.0); // chama de acetileno (~2700 K)
    if (id == 10203) return vec4(0.32, 1.00, 0.42, 0.0); // trítio (fósforo verde)
    if (id == 10204) return vec4(1.00, 0.78, 0.52, 0.0); // incandescente (~2900 K): lanterna de capacete
    if (id == 10205) return vec4(0.30, 0.85, 1.00, 0.0); // fogo das almas
    if (id == 10206) return vec4(0.80, 0.92, 1.00, 0.0); // lanterna do mar, vara do End, sinalizador
    if (id == 10207) return vec4(1.00, 0.14, 0.06, 0.0); // redstone
    if (id == 10208) return vec4(0.68, 0.32, 1.00, 0.0); // roxo (obsidiana chorona, ametista)
    // tipos pedidos pelo mod (lights.json, cores sugeridas em sRGB / 255)
    if (id == 10210) return vec4(1.00, 0.376, 0.125, 0.0); // ember_glow: brasa, 600-900 °C
    if (id == 10211) return vec4(1.00, 0.588, 0.235, 0.0); // furnace_glow: fornalha, 900-1500 °C
    if (id == 10212) return vec4(1.00, 0.886, 0.667, 0.0); // white_hot: acima de 1500 °C
    if (id == 10213) return vec4(0.804, 0.863, 1.00, -1.0); // electric_arc: arco elétrico (tremeluz)
    if (id == 10214) return vec4(0.353, 0.549, 1.00, 0.0); // bunsen_flame: chama azul
    if (id == 10215) return vec4(0.667, 0.431, 1.00, 0.0); // ion_beam: feixe de íons
    if (id == 10216) return vec4(0.314, 0.667, 1.00, 0.0); // cherenkov: azul Cherenkov
    if (id == 10217) return vec4(1.00, 0.804, 0.275, 0.0); // cleanroom_yellow: sala limpa
    if (id == 10218) return vec4(1.00, 0.725, 0.353, 0.0); // indicator_lamp: luzes de painel
    if (id == 10219) return vec4(1.00, 0.510, 0.902, 0.0); // fusion_plasma: plasma do Tokamak (Balmer, rosa-violeta)
    if (id == 10220) return vec4(0.471, 1.00, 0.706, 0.0); // shield_aurora: escudo magnético (verde de aurora)
    if (id == 10221) return vec4(0.925, 0.925, 1.00, 0.0); // annihilation: reator de aniquilação (branco-azulado)
    if (id == 10222) return vec4(1.00, 0.839, 0.471, 0.0); // silicate_lava: lava de Io (255, 214, 120)
    if (id == 10223) return vec4(0.804, 0.863, 1.00, 0.0); // separator_plasma: tocha de argônio do Separador (205, 220, 255)
    if (id == 10224) return vec4(0.667, 1.00, 0.941, 0.0); // assembly_field: campo do Assimilador de Matéria (170, 255, 240)
    if (id == 10225) return vec4(0.784, 0.588, 1.00, 0.0); // teleport_field: Placa de Teleporte pronta (200, 150, 255)
    if (id == 10226) return vec4(0.353, 1.00, 0.588, 0.0); // emerald_anchor: Âncora de Esmeralda ligada (90, 255, 150)
    // P27: luzinhas de estado da Estufa de Cúpula (cor pelo estado lamp=)
    if (id == 10227) return vec4(0.188, 1.000, 0.376, 0.0); // greenhouse_lamp verde (48, 255, 96)
    if (id == 10228) return vec4(1.000, 0.125, 0.125, 0.0); // greenhouse_lamp vermelha (255, 32, 32)
    if (id == 10229) return vec4(1.000, 0.816, 0.125, 0.0); // greenhouse_lamp amarela (255, 208, 32)
    // P29: lâmpadas elétricas, da mais quente à mais fria, e a luzinha do Quadro de Luz
    if (id == 10230) return vec4(1.000, 0.620, 0.314, 0.0); // carbon_bulb: filamento de carvão, ~2000 K (255, 158, 80)
    if (id == 10231) return vec4(1.000, 0.839, 0.627, 0.0); // tungsten_bulb: tungstênio, ~2700 K (255, 214, 160)
    if (id == 10232) return vec4(0.894, 0.949, 1.000, 0.0); // fluorescent_light: ~4100 K, levemente verde-azulada (228, 242, 255)
    if (id == 10233) return vec4(0.965, 0.976, 1.000, 0.0); // led_panel: branco neutro ~5000 K (246, 249, 255)
    if (id == 10234) return vec4(0.314, 0.878, 0.353, 0.0); // breaker_panel status=green (0x50E05A)
    if (id == 10235) return vec4(1.000, 0.784, 0.157, 0.0); // breaker_panel status=yellow (0xFFC828)
    // P30: pontos quânticos emitem numa faixa estreita: a cor sugerida vai para o espaço linear (mais
    // saturada que as outras luzes, que usam a cor sRGB direto), para a sala ficar da cor de verdade
    if (id == 10236) return vec4(0.957, 0.957, 1.000, 0.0); // quantum_dot_white (250, 250, 255)
    if (id == 10237) return vec4(1.000, 0.267, 0.009, 0.0); // quantum_dot_orange (255, 140, 30)
    if (id == 10238) return vec4(1.000, 0.050, 0.865, 0.0); // quantum_dot_magenta (235, 60, 220)
    if (id == 10239) return vec4(0.157, 0.523, 1.000, 0.0); // quantum_dot_light_blue (110, 190, 255)
    if (id == 10240) return vec4(1.000, 0.836, 0.017, 0.0); // quantum_dot_yellow (255, 235, 40)
    if (id == 10241) return vec4(0.267, 1.000, 0.017, 0.0); // quantum_dot_lime (140, 255, 40)
    if (id == 10242) return vec4(1.000, 0.267, 0.523, 0.0); // quantum_dot_pink (255, 140, 190)
    if (id == 10243) return vec4(0.882, 0.882, 1.000, 0.0); // quantum_dot_gray (170, 170, 180)
    if (id == 10244) return vec4(0.932, 0.932, 1.000, 0.0); // quantum_dot_light_gray (215, 215, 222)
    if (id == 10245) return vec4(0.011, 1.000, 1.000, 0.0); // quantum_dot_cyan (30, 230, 230)
    if (id == 10246) return vec4(0.311, 0.041, 1.000, 0.0); // quantum_dot_purple (150, 60, 255)
    if (id == 10247) return vec4(0.028, 0.078, 1.000, 0.0); // quantum_dot_blue (50, 80, 255)
    if (id == 10248) return vec4(1.000, 0.325, 0.071, 0.0); // quantum_dot_brown (200, 120, 60)
    if (id == 10249) return vec4(0.024, 1.000, 0.057, 0.0); // quantum_dot_green (40, 220, 60)
    if (id == 10250) return vec4(1.000, 0.009, 0.009, 0.0); // quantum_dot_red (255, 30, 30)
    if (id == 10251) return vec4(0.157, 0.028, 1.000, 0.0); // quantum_dot_black (110, 50, 255)
    if (id == 10252) return vec4(0.588, 0.824, 1.000, 0.0); // nanite_swarm: enxame da Estação de Nanorreparo (150, 210, 255)
    if (id == 10253) return vec4(0.588, 0.784, 1.000, 0.0); // display_screen: tela do Computador de Voo (150, 200, 255)
    if (id == 10254) return vec4(0.235, 1.000, 0.431, 0.0); // crt_phosphor_green: Terminal de Fósforo Verde (60, 255, 110)
    if (id == 10255) return vec4(0.882, 0.922, 1.000, 0.0); // lcd_backlight: Computador Tudo-em-um (225, 235, 255)
    if (id == 10256) return vec4(0.353, 0.902, 1.000, 0.0); // hologram_cyan: Display Holográfico (90, 230, 255)
    if (id == 10257) return vec4(0.922, 0.933, 0.961, 0.0); // pocket_wall: Parede Dimensional (235, 238, 245)
    if (id == 10258) return vec4(0.985, 0.937, 0.730, 0.0); // gas_mantle: camisa de tório e cério (255, 236, 190), um pouco esverdeada
    if (id == 10259) return vec4(1.000, 0.540, 0.220, 0.0); // Tocha do Calabouço: chama pequena, mais alaranjada
    if (id == 10260) return vec4(0.784, 0.588, 1.000, 0.0); // Base de Bolso pronta: mesmo violeta da Placa de Teleporte
    if (id == 10261) return vec4(0.376, 1.000, 0.502, 0.0); // Relógio de LED: dígitos verdes (96, 255, 128)
    if (id == 10262) return vec4(1.000, 0.470, 0.160, 0.0); // fogão a lenha: brasa alaranjada
    if (id == 10263) return vec4(0.353, 0.549, 1.000, 0.0); // fogão a gás: chama azul, como o bico de Bunsen
    // 10209 = generic: cor de tocha (abaixo)
    return vec4(TORCH_R, TORCH_G, TORCH_B, 0.0);         // tochas, lava, fornos, máquinas e o resto
}

// Mapa 3D de luz colorida: volume de COLORED_LIGHT_RANGE blocos em volta da câmera (metade disso na vertical)
#define VOX_XZ COLORED_LIGHT_RANGE
#define VOX_Y  (COLORED_LIGHT_RANGE / 2)
#define VOX_SIZE ivec3(VOX_XZ, VOX_Y, VOX_XZ)
// voxel: 0 = ar, 1 = bloco sólido, 2.. = fonte de luz (2 = luz comum, 3 + n = ID 10200 + n)
#include "/lib/light_overrides.glsl"
uint voxelCodeFromId(int id) {
    if (id >= ID_RADIOACTIVE && id < ID_LIGHT_FIRST) id = radioactiveLightId(id);
    if (id >= ID_LIGHT_FIRST && id <= ID_LIGHT_LAST) return uint(3 + id - ID_LIGHT_FIRST);
    return 2u;
}
int idFromVoxelCode(uint c) { return c >= 3u ? ID_LIGHT_FIRST + int(c) - 3 : ID_EMISSIVE; }

// ---------- transparência por pontilhado (o TAA mistura os pontos numa transparência lisa) ----------
#define ID_SLIME 10300 // entity.properties
#define ID_METEOR 10301 // periodic_elements:meteor
#define ID_ROCKET 10302 // periodic_elements:rocket
#define ID_FUSION_BOLT    10303 // periodic_elements:fusion_bolt (P22)
#define ID_ANTIMATTER_ORB 10304 // periodic_elements:antimatter_orb (P22)
#define ID_MUZZLE_FLASH   10305 // periodic_elements:muzzle_flash (P21)
// cores pedidas pelo mod (sRGB / 255): laranja-dourado (255,190,90) e magenta-violeta (236,140,255)
#define FUSION_BOLT_COLOR    vec3(1.000, 0.745, 0.353)
#define ANTIMATTER_ORB_COLOR vec3(0.925, 0.549, 1.000)
#define MUZZLE_FLASH_COLOR   vec3(1.000, 0.784, 0.471) // (255,200,120), pedida pelo mod
#define FUSION_BOLT_RANGE    8.0  // blocos
#define MUZZLE_FLASH_RANGE   6.0
#define ORB_LIFETIME         10.0 // s: a bola de antimatéria some calada aos 200 ticks (sem clarão)
#define ANTIMATTER_ORB_RANGE 12.0
#define FLASH_RANGE          16.0 // clarão da aniquilação
#define FLASH_TIME           0.45 // segundos até apagar
// P35 e P3 (3.106/3.109): bichos do mod cuja camada _glow ilumina o lugar (dynLight tipos 4 a 6)
#define ID_LOST_MINER       10306 // periodic_elements:lost_miner: lâmpada de carbureto do capacete
#define ID_EUROPAN_PREDATOR 10307 // periodic_elements:europan_predator: pontos ciano
#define ID_PLUME_JELLYFISH  10308 // periodic_elements:plume_jellyfish: medusa inteira azul-clara
#define MINER_LAMP_RANGE     6.0
#define PREDATOR_LIGHT_RANGE 5.0
#define JELLYFISH_LIGHT_RANGE 7.0
#define PREDATOR_LIGHT_COLOR  vec3(0.235, 0.941, 0.863) // (60, 240, 220), pedida pelo mod
#define JELLYFISH_LIGHT_COLOR vec3(0.588, 0.784, 1.000) // (150, 200, 255)
#define DYN_SLOTS  16 // bolas em voo que iluminam ao mesmo tempo (as que passam disso só brilham)
#define FLASH_SLOTS 4
#define ID_FUSION_PLASMA 10219
#define ID_SHIELD_AURORA 10220
#define ID_ANNIHILATION  10221
#define ID_WHITE_HOT     10212
#define ID_FURNACE_GLOW  10211
float ditherNoise(vec2 frag) {
    #if AA_MODE == 2
    frag += 5.588238 * float(frameCounter % 64);   // muda a cada quadro: o TAA tira a média
    return fract(52.9829189 * fract(dot(frag, vec2(0.06711056, 0.00583715))));
    #else
    ivec2 p = ivec2(frag) & 3;                        // Bayer 4x4 fixo (sem TAA)
    int b[16] = int[16](0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5);
    return (float(b[p.y * 4 + p.x]) + 0.5) / 16.0;
    #endif
}

// ---------- TAA: deslocamento sub-pixel da câmera (Halton 2,3; 8 posições) ----------
vec2 taaOffset() {
    int i = frameCounter % 8 + 1;
    vec2 h = vec2(0.0);
    float f = 0.5; for (int k = i; k > 0; k /= 2) { h.x += f * float(k % 2); f *= 0.5; }
    f = 1.0 / 3.0; for (int k = i; k > 0; k /= 3) { h.y += f * float(k % 3); f /= 3.0; }
    return (h - 0.5) * 2.0 / vec2(viewWidth, viewHeight); // em NDC
}
vec4 taaJitter(vec4 p) {
    #if AA_MODE == 2
    p.xy += taaOffset() * p.w;
    #endif
    return p;
}

// ---------- Vento nas folhas e plantas ----------
// Quanto cada vértice pode balançar (0 = preso): folhas inteiras; plantas só na ponta
// (topo da textura, v < mc_midTexCoord.v); plantas altas emendam as duas metades em 0,5.
float windAmount(int id, bool topVertex) {
    if (id == ID_LEAVES)    return 0.55;
    if (id == ID_PLANT || id == ID_GLOW_PLANT) return topVertex ? 1.0 : 0.0;
    if (id == ID_TALL_LOW)  return topVertex ? 0.5 : 0.0;
    if (id == ID_TALL_HIGH) return topVertex ? 1.0 : 0.5;
    return 0.0;
}
// Deslocamento em blocos (espaço do mundo). Duas partes:
//  - balanço: senoide lenta e suave, empurrada por rajadas que passam pelo terreno;
//  - tremor: soma de senoides rápidas com frequências que não se repetem, fase por vértice,
//    o que dá o movimento picado de folhas soltas.
// Na chuva e na tempestade o vento fica mais forte e o tremor mais rápido (sem saltos:
// o shader mistura um tremor calmo com um de tempestade em vez de acelerar o relógio).
vec3 windOffset(vec3 wp, float amount) {
    #ifndef WAVING_FOLIAGE
    return vec3(0.0);
    #else
    // longe, o balanço fica menor que um pixel e só faz a folhagem cintilar: some aos poucos
    amount *= 1.0 - smoothstep(40.0, 80.0, length(wp - cameraPosition));
    if (amount <= 0.0) return vec3(0.0);
    float t = frameTimeCounter * WIND_SPEED;
    float storm = clamp(rainStrength * 0.5 + thunderStrength, 0.0, 1.0);
    vec2 dir = normalize(vec2(1.0, 0.35));
    // rajadas: faixas largas que atravessam o terreno na direção do vento
    float gust = 0.5 + 0.5 * sin(dot(wp.xz, dir) * 0.045 - t * 0.55 + 1.7 * sin(t * 0.13));
    gust = mix(gust, 1.0, storm * 0.5);
    // balanço lento
    float swell = sin(t * 0.8 + dot(wp.xz, vec2(0.17, 0.06))) + 0.35 * sin(t * 1.9 + wp.x * 0.3);
    vec3 off = vec3(dir.x, 0.0, dir.y) * (swell * 0.5 + 0.6 * storm) * mix(0.04, 0.11, storm);
    // tremor picado (fase diferente em cada vértice)
    float ph = dot(wp, vec3(1.71, 2.33, 1.37));
    vec3 calm = vec3(sin(t * 3.1 + ph) * sin(t * 1.3 + ph * 0.7),
                     sin(t * 4.3 + ph * 1.3) * 0.5,
                     sin(t * 2.7 + ph * 0.9) * sin(t * 1.9 + ph * 1.1));
    vec3 wild = vec3(sin(t * 7.9 + ph) * sin(t * 3.3 + ph * 0.6),
                     sin(t * 9.7 + ph * 1.4) * 0.6,
                     sin(t * 6.1 + ph * 0.8) * sin(t * 4.7 + ph * 1.2));
    off += mix(calm, wild, storm) * mix(0.025, 0.07, storm) * (0.35 + 0.65 * gust);
    return off * amount * WIND_STRENGTH * (1.0 + 0.6 * rainStrength);
    #endif
}

#endif
